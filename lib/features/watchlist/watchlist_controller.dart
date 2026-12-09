import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../data/storage/key_value_store.dart';
import '../../domain/stock.dart';
import '../../domain/watchlist.dart';

/// Owns all watchlists and persists every change.
class WatchlistController extends ChangeNotifier {
  WatchlistController(this._store);

  static const _key = 'watchlists_v1';
  static const maxNameLength = 30;

  final KeyValueStore _store;
  final List<Watchlist> _lists = [];
  String? _selectedId;
  int _idSeq = 0;

  List<Watchlist> get lists => List.unmodifiable(_lists);

  /// Currently shown watchlist (kept here so it survives tab switches).
  Watchlist? get selected {
    if (_lists.isEmpty) return null;
    return _lists.firstWhere((l) => l.id == _selectedId, orElse: () => _lists.first);
  }

  void select(String id) {
    _selectedId = id;
    notifyListeners();
  }

  void load() {
    final raw = _store.getString(_key);
    if (raw == null) {
      // First launch only: start with one sensible list. If the user later
      // deletes everything we respect that (the key will then exist).
      _lists.add(Watchlist(
        id: _newId(),
        name: 'My Watchlist',
        symbols: const ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'SBIN'],
      ));
      _save();
      return;
    }
    try {
      final j = jsonDecode(raw) as Map<String, Object?>;
      _lists
        ..clear()
        ..addAll((j['lists'] as List)
            .map((e) => Watchlist.fromJson(Map<String, Object?>.from(e as Map)))
            // Drop symbols that no longer exist rather than crash on them.
            .map((l) => l.copyWith(
                symbols: l.symbols.where(kStocksBySymbol.containsKey).toList())));
      _selectedId = j['selected'] as String?;
      _idSeq = j['seq'] as int? ?? _lists.length;
    } catch (e) {
      debugPrint('Watchlist data unreadable, starting empty: $e');
      _lists.clear();
    }
  }

  /// Returns an error message if [name] is unusable, otherwise null.
  String? validateName(String name, {String? ignoreId}) {
    final n = name.trim();
    if (n.isEmpty) return 'Name cannot be empty';
    if (n.length > maxNameLength) return 'Max $maxNameLength characters';
    final taken = _lists.any(
        (l) => l.id != ignoreId && l.name.toLowerCase() == n.toLowerCase());
    return taken ? 'A watchlist with this name already exists' : null;
  }

  Watchlist create(String name) {
    final list = Watchlist(id: _newId(), name: name.trim());
    _lists.add(list);
    _selectedId = list.id;
    _commit();
    return list;
  }

  void rename(String id, String name) => _update(id, (l) => l.copyWith(name: name.trim()));

  void delete(String id) {
    _lists.removeWhere((l) => l.id == id);
    _commit();
  }

  void addSymbols(String id, Iterable<String> symbols) => _update(id, (l) {
        final next = [...l.symbols];
        for (final s in symbols) {
          if (kStocksBySymbol.containsKey(s) && !next.contains(s)) next.add(s);
        }
        return l.copyWith(symbols: next);
      });

  void removeSymbol(String id, String symbol) =>
      _update(id, (l) => l.copyWith(symbols: l.symbols.where((s) => s != symbol).toList()));

  void insertSymbol(String id, int index, String symbol) => _update(id, (l) {
        if (l.symbols.contains(symbol)) return l;
        final next = [...l.symbols]..insert(index.clamp(0, l.symbols.length), symbol);
        return l.copyWith(symbols: next);
      });

  /// [newIndex] is the final index (as in `ReorderableListView.onReorderItem`).
  void reorder(String id, int oldIndex, int newIndex) => _update(id, (l) {
        final next = [...l.symbols];
        next.insert(newIndex, next.removeAt(oldIndex));
        return l.copyWith(symbols: next);
      });

  void _update(String id, Watchlist Function(Watchlist) change) {
    final i = _lists.indexWhere((l) => l.id == id);
    if (i < 0) return;
    _lists[i] = change(_lists[i]);
    _commit();
  }

  String _newId() => 'wl${++_idSeq}';

  void _commit() {
    notifyListeners();
    _save();
  }

  Future<void> _save() => _store.setString(
        _key,
        jsonEncode({
          'seq': _idSeq,
          'selected': _selectedId,
          'lists': _lists.map((l) => l.toJson()).toList(),
        }),
      );
}
