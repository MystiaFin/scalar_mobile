import 'dart:math';
import '../models/transaction.dart';

/// Build with `--dart-define=DEMO=true` to run without the Go backend.
const kDemo = bool.fromEnvironment('DEMO');

/// In-memory sample data that stands in for the scalar-engine API.
class DemoStore {
  DemoStore._() {
    _seed();
  }
  static final instance = DemoStore._();

  final List<Transaction> _txns = [];
  int _nextId = 1;
  int _syncRound = 0;

  // merchant, category, min, max (IDR), isExpense
  static const _templates = [
    ['GoFood - Warteg Bahari', 'food & drink', 25000, 60000, true],
    ['GrabFood - Ayam Geprek', 'food & drink', 20000, 45000, true],
    ['Kopi Kenangan', 'food & drink', 18000, 35000, true],
    ['Starbucks Senayan', 'food & drink', 45000, 90000, true],
    ['Indomaret', 'shopping', 15000, 120000, true],
    ['Alfamart', 'shopping', 12000, 95000, true],
    ['Tokopedia', 'shopping', 75000, 450000, true],
    ['Shopee', 'shopping', 50000, 350000, true],
    ['GoRide', 'transport', 12000, 30000, true],
    ['GrabBike', 'transport', 10000, 28000, true],
    ['KRL Commuter Line', 'transport', 5000, 15000, true],
    ['Pertamina SPBU', 'transport', 50000, 150000, true],
    ['Netflix', 'entertainment', 54000, 54000, true],
    ['Spotify Premium', 'entertainment', 54990, 54990, true],
    ['CGV Grand Indonesia', 'entertainment', 50000, 100000, true],
    ['Kimia Farma', 'health', 35000, 150000, true],
    ['Halodoc', 'health', 50000, 120000, true],
  ];

  static const _monthly = [
    ['Gaji PT Maju Bersama', 'transfer', 7500000, false, 1],
    ['Kos Bulanan', 'utilities', 1800000, true, 2],
    ['PLN Token Listrik', 'utilities', 200000, true, 3],
    ['Telkomsel Paket Data', 'utilities', 100000, true, 5],
    ['Biznet Home', 'utilities', 330000, true, 8],
    ['Transfer BCA ke Ibu', 'transfer', 1000000, true, 10],
  ];

  void _seed() {
    final rnd = Random(42);
    final now = DateTime.now();
    for (var m = 0; m < 3; m++) {
      final month = DateTime(now.year, now.month - m);
      final lastDay = m == 0
          ? now.day
          : DateTime(month.year, month.month + 1, 0).day;
      for (final t in _monthly) {
        final day = t[4] as int;
        if (day > lastDay) continue;
        _add(t[0] as String, t[1] as String, (t[2] as int).toDouble(),
            t[3] as bool, DateTime(month.year, month.month, day), true);
      }
      final count = (lastDay * 1.1).round();
      for (var i = 0; i < count; i++) {
        final t = _templates[rnd.nextInt(_templates.length)];
        final min = t[2] as int, max = t[3] as int;
        final amount = min == max
            ? min
            : ((min + rnd.nextInt(max - min)) / 500).round() * 500;
        final day = 1 + rnd.nextInt(lastDay);
        _add(t[0] as String, t[1] as String, amount.toDouble(), true,
            DateTime(month.year, month.month, day), rnd.nextDouble() > 0.2);
      }
    }
    _sort();
  }

  void _add(String merchant, String category, double amount, bool isExpense,
      DateTime date, bool confirmed, [String? description]) {
    _txns.add(Transaction(
      id: _nextId++,
      merchant: merchant,
      amount: amount,
      category: category,
      isExpense: isExpense,
      date: date,
      confirmed: confirmed,
      description: description,
    ));
  }

  void _sort() => _txns.sort((a, b) => b.date.compareTo(a.date));

  Future<List<Transaction>> getTransactions() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_txns);
  }

  Future<void> update(int id, Map<String, dynamic> data) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final i = _txns.indexWhere((t) => t.id == id);
    if (i < 0) return;
    final old = _txns[i];
    final updated = Transaction(
      id: old.id,
      merchant: old.merchant,
      amount: old.amount,
      category: data['category'] ?? old.category,
      isExpense: data['is_expense'] ?? old.isExpense,
      date: old.date,
      confirmed: data['confirmed'] ?? old.confirmed,
      description: data['description'] ?? old.description,
    );
    _txns[i] = updated;
    // "Save as default for this merchant" also recategorises past entries.
    if (updated.confirmed) {
      for (var j = 0; j < _txns.length; j++) {
        final t = _txns[j];
        if (t.merchant == old.merchant && t.id != id) {
          _txns[j] = Transaction(
            id: t.id,
            merchant: t.merchant,
            amount: t.amount,
            category: updated.category,
            isExpense: updated.isExpense,
            date: t.date,
            confirmed: true,
            description: t.description,
          );
        }
      }
    }
  }

  static const _emailBatches = [
    [
      ['Shopee', 'shopping', 189000.0, 'Struk ShopeePay dari email'],
      ['GoFood - Bakmi GM', 'food & drink', 67000.0, 'Gojek receipt'],
      ['BCA m-Transfer', 'transfer', 250000.0, 'Notifikasi BCA'],
    ],
    [
      ['Traveloka - KAI Argo Parahyangan', 'transport', 150000.0,
        'E-ticket Traveloka'],
      ['Grab - GrabCar', 'transport', 48000.0, 'Grab e-receipt'],
    ],
    [
      ['Tokopedia', 'shopping', 312000.0, 'Invoice Tokopedia'],
    ],
  ];

  /// Pretends to read new bank / e-wallet emails and parse them with the LLM.
  /// Returns how many new transactions were found.
  Future<int> syncFromEmail() async {
    await Future.delayed(const Duration(milliseconds: 2200));
    if (_syncRound >= _emailBatches.length) return 0;
    final batch = _emailBatches[_syncRound++];
    final now = DateTime.now();
    for (final e in batch) {
      _add(e[0] as String, e[1] as String, e[2] as double, true, now, false,
          e[3] as String);
    }
    _sort();
    return batch.length;
  }
}

/// Month the screens open on. Early in a month the demo opens on the
/// previous (full) month so the first screen isn't nearly empty.
DateTime initialMonth() {
  final now = DateTime.now();
  if (kDemo && now.day < 15) return DateTime(now.year, now.month - 1);
  return DateTime(now.year, now.month);
}
