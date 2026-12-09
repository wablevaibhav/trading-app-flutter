import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../../data/market/market_feed.dart';
import '../../domain/holding.dart';
import '../trade/portfolio_controller.dart';

enum SortField { pnl, symbol, value }

class HoldingsSort {
  const HoldingsSort(this.field, {required this.ascending});
  final SortField field;
  final bool ascending;

  @override
  bool operator ==(Object other) =>
      other is HoldingsSort && other.field == field && other.ascending == ascending;
  @override
  int get hashCode => Object.hash(field, ascending);
}

class HoldingsSummary {
  const HoldingsSummary({this.investedPaise = 0, this.valuePaise = 0});
  final int investedPaise;
  final int valuePaise;

  int get pnlPaise => valuePaise - investedPaise;
  int get pnlBps => Money.bps(pnlPaise, investedPaise);

  @override
  bool operator ==(Object other) =>
      other is HoldingsSummary &&
      other.investedPaise == investedPaise &&
      other.valuePaise == valuePaise;
  @override
  int get hashCode => Object.hash(investedPaise, valuePaise);
}

/// Derives the sorted symbol order and the aggregate summary for Holdings.
///
/// It listens only to the quotes of *held* symbols, recomputes at most once per
/// event-loop turn (so 10 simultaneous ticks cost one pass), and only notifies
/// when something actually changed. [order] changes rarely (only when ranking
/// changes), so the list is not rebuilt on every tick; each row binds to its
/// own quote for live numbers.
class HoldingsViewModel {
  HoldingsViewModel(this._feed, this._portfolio) {
    _portfolio.addListener(_rebind);
    sort.addListener(_schedule);
    _rebind();
  }

  final MarketFeed _feed;
  final PortfolioController _portfolio;

  final ValueNotifier<HoldingsSort> sort =
      ValueNotifier(const HoldingsSort(SortField.pnl, ascending: false));
  final ValueNotifier<List<String>> order = ValueNotifier(const []);
  final ValueNotifier<HoldingsSummary> summary = ValueNotifier(const HoldingsSummary());

  final Set<String> _bound = {};
  bool _pending = false;
  bool _disposed = false;

  /// Tapping the active field flips direction; a new field uses its natural one.
  void toggleSort(SortField field) {
    final s = sort.value;
    sort.value = s.field == field
        ? HoldingsSort(field, ascending: !s.ascending)
        : HoldingsSort(field, ascending: field == SortField.symbol);
  }

  void _rebind() {
    final held = _portfolio.holdings.keys.toSet();
    for (final s in _bound.difference(held)) {
      _feed.quote(s).removeListener(_schedule);
    }
    for (final s in held.difference(_bound)) {
      _feed.quote(s).addListener(_schedule);
    }
    _bound
      ..clear()
      ..addAll(held);
    _schedule();
  }

  void _schedule() {
    if (_pending || _disposed) return;
    _pending = true;
    scheduleMicrotask(() {
      _pending = false;
      if (!_disposed) _recompute();
    });
  }

  void _recompute() {
    final metrics = [
      for (final h in _portfolio.holdings.values)
        HoldingMetrics(h, _feed.current(h.symbol).ltpPaise),
    ];
    var invested = 0, value = 0;
    for (final m in metrics) {
      invested += m.holding.investedPaise;
      value += m.valuePaise;
    }
    final next = HoldingsSummary(investedPaise: invested, valuePaise: value);
    if (next != summary.value) summary.value = next;

    final s = sort.value;
    int key(HoldingMetrics m) => switch (s.field) {
          SortField.pnl => m.pnlPaise,
          SortField.value => m.valuePaise,
          SortField.symbol => 0,
        };
    metrics.sort((a, b) {
      final c = s.field == SortField.symbol
          ? a.holding.symbol.compareTo(b.holding.symbol)
          : key(a).compareTo(key(b));
      final r = s.ascending ? c : -c;
      return r != 0 ? r : a.holding.symbol.compareTo(b.holding.symbol);
    });
    final symbols = [for (final m in metrics) m.holding.symbol];
    if (!listEquals(symbols, order.value)) order.value = symbols;
  }

  void dispose() {
    _disposed = true;
    _portfolio.removeListener(_rebind);
    for (final s in _bound) {
      _feed.quote(s).removeListener(_schedule);
    }
    sort.dispose();
    order.dispose();
    summary.dispose();
  }
}
