import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../../data/storage/key_value_store.dart';
import '../../domain/holding.dart';
import '../../domain/order.dart';
import 'order_validator.dart';

const int kStartingBalancePaise = 10000000 * 10; // ₹10,00,000.00

class OrderRejected implements Exception {
  OrderRejected(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Wallet, holdings and order history. Persisted as one JSON document so the
/// three can never be saved out of sync with each other.
class PortfolioController extends ChangeNotifier {
  PortfolioController(this._store, {int startingBalancePaise = kStartingBalancePaise})
      : _startingBalance = startingBalancePaise,
        _balance = startingBalancePaise;

  static const _key = 'portfolio_v1';

  final KeyValueStore _store;
  final int _startingBalance;
  int _balance;
  final Map<String, Holding> _holdings = {};
  final List<Order> _orders = []; // newest first

  int get balancePaise => _balance;
  Map<String, Holding> get holdings => Map.unmodifiable(_holdings);
  List<Order> get orders => List.unmodifiable(_orders);
  int heldQuantity(String symbol) => _holdings[symbol]?.quantity ?? 0;
  Holding? holding(String symbol) => _holdings[symbol];

  void load() {
    final raw = _store.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, Object?>;
      final holdings = (j['holdings'] as List)
          .map((e) => Holding.fromJson(Map<String, Object?>.from(e as Map)));
      final orders = (j['orders'] as List)
          .map((e) => Order.fromJson(Map<String, Object?>.from(e as Map)));
      _balance = j['balance'] as int;
      _holdings
        ..clear()
        ..addEntries(holdings.map((h) => MapEntry(h.symbol, h)));
      _orders
        ..clear()
        ..addAll(orders);
    } catch (e) {
      // Corrupt data: fall back to a fresh account instead of crashing on boot.
      debugPrint('Portfolio data unreadable, starting fresh: $e');
      _reset();
    }
  }

  /// Executes a market order at [ltpPaise] (the LTP at the moment of
  /// submission). Throws [OrderRejected] if validation fails.
  Future<Order> placeOrder({
    required String symbol,
    required Side side,
    required int quantity,
    required int ltpPaise,
  }) async {
    final check = validateOrder(
      side: side,
      rawQuantity: quantity.toString(),
      ltpPaise: ltpPaise,
      balancePaise: _balance,
      heldQuantity: heldQuantity(symbol),
    );
    if (!check.isValid) throw OrderRejected(check.error ?? 'Invalid order');

    final order = Order(
      id: (_orders.isEmpty ? 0 : _orders.first.id) + 1,
      symbol: symbol,
      side: side,
      quantity: quantity,
      pricePaise: ltpPaise,
      executedAt: DateTime.now(),
    );
    final value = order.valuePaise;
    final existing = _holdings[symbol];

    if (side == Side.buy) {
      _balance -= value;
      _holdings[symbol] = Holding(
        symbol: symbol,
        quantity: (existing?.quantity ?? 0) + quantity,
        investedPaise: (existing?.investedPaise ?? 0) + value,
      );
    } else {
      final held = existing!; // validated above
      _balance += value;
      final remaining = held.quantity - quantity;
      if (remaining == 0) {
        _holdings.remove(symbol);
      } else {
        // Release cost basis proportionally to the shares sold.
        final released = Money.mulDivRound(held.investedPaise, quantity, held.quantity);
        _holdings[symbol] = Holding(
          symbol: symbol,
          quantity: remaining,
          investedPaise: held.investedPaise - released,
        );
      }
    }
    _orders.insert(0, order);
    notifyListeners();
    await _save();
    return order;
  }

  /// Back to the starting balance with no holdings or orders.
  Future<void> resetAccount() async {
    _reset();
    notifyListeners();
    await _save();
  }

  void _reset() {
    _balance = _startingBalance;
    _holdings.clear();
    _orders.clear();
  }

  Future<void> _save() => _store.setString(
        _key,
        jsonEncode({
          'balance': _balance,
          'holdings': _holdings.values.map((h) => h.toJson()).toList(),
          'orders': _orders.map((o) => o.toJson()).toList(),
        }),
      );
}
