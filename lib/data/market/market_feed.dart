import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/quote.dart';
import '../../domain/stock.dart';

/// Mock market-data feed: the single source of price data for the whole app.
///
/// * One [ValueNotifier] per symbol, so a widget bound to RELIANCE is only
///   rebuilt when RELIANCE moves.
/// * A single periodic timer drives every stock. Each wake-up applies however
///   many ticks are "due" at [tickRate] and notifies **once** per stock, so
///   stress rates (50 ticks/s per stock) coalesce into at most one UI update
///   per symbol per wake-up instead of flooding the framework.
/// * Prices are integer paise on a 5-paise tick size, with a gentle pull back
///   towards the previous close and a ±20% circuit limit.
class MarketFeed {
  MarketFeed({
    Random? random,
    double ticksPerSecondPerStock = 2,
    this.interval = const Duration(milliseconds: 100),
    List<Stock> stocks = kStocks,
  })  : _rng = random ?? Random(),
        tickRate = ValueNotifier(ticksPerSecondPerStock) {
    for (final s in stocks) {
      _quotes[s.symbol] = ValueNotifier(Quote(
        symbol: s.symbol,
        ltpPaise: s.basePricePaise,
        prevClosePaise: s.basePricePaise,
      ));
      _due[s.symbol] = _rng.nextDouble(); // de-synchronise the stocks
    }
  }

  static const int tickSizePaise = 5;
  static const int maxStepsPerWakeup = 50;
  static const double minRate = 0.5;
  static const double maxRate = 50;

  final Duration interval;
  final Random _rng;
  final Map<String, ValueNotifier<Quote>> _quotes = {};
  final Map<String, double> _due = {};

  /// Ticks per second **per stock**. Change at runtime (e.g. debug sheet).
  final ValueNotifier<double> tickRate;

  /// Total ticks/second actually emitted over the last second (diagnostics).
  final ValueNotifier<int> measuredTps = ValueNotifier(0);

  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  Duration _lastWake = Duration.zero;
  Duration _windowStart = Duration.zero;
  int _windowTicks = 0;

  Iterable<String> get symbols => _quotes.keys;

  /// Live price for [symbol]. Always holds the *current* quote, so a widget
  /// that mounts later (e.g. after navigating back) starts up to date.
  ValueListenable<Quote> quote(String symbol) {
    final q = _quotes[symbol];
    if (q == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown symbol');
    return q;
  }

  Quote current(String symbol) => (quote(symbol) as ValueNotifier<Quote>).value;

  bool get isRunning => _timer != null;

  void start() {
    if (_timer != null) return;
    _clock.start();
    _lastWake = _clock.elapsed;
    _windowStart = _lastWake;
    _timer = Timer.periodic(interval, (_) {
      final now = _clock.elapsed;
      // Clamp so a long pause (backgrounded app) doesn't produce a burst.
      final dt = min((now - _lastWake).inMicroseconds / 1e6, 0.5);
      _lastWake = now;
      advance(dt);
      if (now - _windowStart >= const Duration(seconds: 1)) {
        measuredTps.value = _windowTicks;
        _windowTicks = 0;
        _windowStart = now;
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
  }

  /// Advances the simulation by [dtSeconds]. Public so tests are deterministic.
  void advance(double dtSeconds) {
    final rate = tickRate.value.clamp(minRate, maxRate);
    for (final entry in _quotes.entries) {
      final due = _due[entry.key]! + rate * dtSeconds;
      final steps = min(due.floor(), maxStepsPerWakeup);
      _due[entry.key] = due - due.floor();
      if (steps <= 0) continue;

      final notifier = entry.value;
      var q = notifier.value;
      final startLtp = q.ltpPaise;
      for (var i = 0; i < steps; i++) {
        q = q.next(_nextPrice(q.ltpPaise, q.prevClosePaise));
      }
      _windowTicks += steps;
      if (q.ltpPaise != startLtp) notifier.value = q;
    }
  }

  int _nextPrice(int ltp, int prevClose) {
    final noise = (_rng.nextDouble() * 2 - 1) * 0.0006; // up to ±6 bps
    final pull = (prevClose - ltp) * 0.002;
    var next = (((ltp + ltp * noise + pull) / tickSizePaise).round()) * tickSizePaise;
    if (next == ltp) next += _rng.nextBool() ? tickSizePaise : -tickSizePaise;
    final lo = (prevClose * 0.8 / tickSizePaise).ceil() * tickSizePaise;
    final hi = (prevClose * 1.2 / tickSizePaise).floor() * tickSizePaise;
    return next.clamp(lo, hi);
  }

  void dispose() {
    stop();
    for (final n in _quotes.values) {
      n.dispose();
    }
    tickRate.dispose();
    measuredTps.dispose();
  }
}
