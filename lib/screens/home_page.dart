import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../services/transaction_service.dart';
import '../models/transaction.dart';
import '../widgets/transaction_card.dart';
import '../demo/demo_store.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _service = TransactionService();
  late Future<List<Transaction>> _transactions;

  DateTime _selectedMonth = initialMonth();

  static const _allCategories = [
    'food & drink', 'transport', 'utilities',
    'entertainment', 'shopping', 'health', 'transfer', 'other',
  ];

  @override
  void initState() {
    super.initState();
    _transactions = _service.getTransactions();
    // Rebuild whenever ChartPage (or anything else) changes the filter
    categoryFilterNotifier.addListener(_onFilterChanged);
    dataVersionNotifier.addListener(_reload);
  }

  void _reload() => setState(() {
        _transactions = _service.getTransactions();
      });

  Future<void> _syncFromEmail() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(
              child: Text('Reading new bank & e-wallet emails\n'
                  'and categorising with AI...'),
            ),
          ],
        ),
      ),
    );
    final found = await DemoStore.instance.syncFromEmail();
    if (!mounted) return;
    Navigator.pop(context);
    if (found > 0) {
      setState(() => _selectedMonth =
          DateTime(DateTime.now().year, DateTime.now().month));
      dataVersionNotifier.value++;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(found > 0
          ? '$found new transactions imported from Gmail'
          : 'Inbox is up to date. No new receipts.'),
    ));
  }

  String _fmt(double v) => 'Rp ${v.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]}.',
      )}';

  Widget _buildSummary(List<Transaction> txns) {
    final colors = Theme.of(context).colorScheme;
    double income = 0, expense = 0;
    for (final t in txns) {
      t.isExpense ? expense += t.amount : income += t.amount;
    }
    final pending = txns.where((t) => !t.confirmed).length;
    Widget tile(String label, String value, Color color) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurface.withOpacity(0.6))),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: color, fontSize: 15)),
            ],
          ),
        );
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(children: [
              tile('Income', _fmt(income), colors.primary),
              tile('Expenses', _fmt(expense), colors.error),
            ]),
            if (pending > 0) ...[
              const SizedBox(height: 12),
              Row(children: [
                Icon(Icons.auto_awesome, size: 16, color: colors.tertiary),
                const SizedBox(width: 6),
                Text('$pending AI-categorised, tap to review',
                    style: TextStyle(fontSize: 12, color: colors.tertiary)),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    categoryFilterNotifier.removeListener(_onFilterChanged);
    dataVersionNotifier.removeListener(_reload);
    super.dispose();
  }

  void _onFilterChanged() => setState(() {});

  List<DateTime> get _months => List.generate(
        12,
        (i) => DateTime(DateTime.now().year, DateTime.now().month - i),
      );

  String _formatMonth(DateTime dt) {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${names[dt.month - 1]} ${dt.year}';
  }

  String _formatDate(DateTime date) {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${names[date.month - 1]} ${date.day}, ${date.year}';
  }

  List<Transaction> _applyFilters(List<Transaction> txns) {
    final activeCategories = categoryFilterNotifier.value;
    return txns.where((t) {
      final matchesMonth = t.date.year == _selectedMonth.year &&
          t.date.month == _selectedMonth.month;
      final matchesCategory = activeCategories.isEmpty ||
          activeCategories.contains(t.category.toLowerCase());
      return matchesMonth && matchesCategory;
    }).toList();
  }

  Map<String, List<Transaction>> _groupByDate(List<Transaction> txns) {
    final grouped = <String, List<Transaction>>{};
    for (final t in txns) {
      grouped.putIfAbsent(_formatDate(t.date), () => []).add(t);
    }
    return grouped;
  }

  void _openCategoryFilter() {
    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
                child: Row(
                  children: [
                    const Text(
                      'Filter by Category',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        categoryFilterNotifier.value = {};
                        setSheetState(() {});
                      },
                      child: const Text('Clear all'),
                    ),
                  ],
                ),
              ),
              const Divider(),
              for (final cat in _allCategories)
                CheckboxListTile(
                  title: Text(cat),
                  value: categoryFilterNotifier.value.contains(cat),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (checked) {
                    final updated = Set<String>.from(categoryFilterNotifier.value);
                    checked! ? updated.add(cat) : updated.remove(cat);
                    categoryFilterNotifier.value = updated;
                    setSheetState(() {});
                  },
                ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateHeader(String label) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_outlined, size: 48,
              color: colors.onSurface.withOpacity(0.25)),
          const SizedBox(height: 12),
          Text('No transactions found',
              style: TextStyle(color: colors.onSurface.withOpacity(0.45))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCategories = categoryFilterNotifier.value;

    return Scaffold(
      appBar: AppBar(
        title: DropdownButton<DateTime>(
          value: _selectedMonth,
          underline: const SizedBox(),
          icon: const Icon(Icons.expand_more),
          style: Theme.of(context).textTheme.titleLarge,
          items: _months
              .map((m) => DropdownMenuItem(value: m, child: Text(_formatMonth(m))))
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedMonth = val);
          },
        ),
        actions: [
          if (kDemo)
            IconButton(
              tooltip: 'Sync from email',
              icon: const Icon(Icons.mark_email_unread_outlined),
              onPressed: _syncFromEmail,
            ),
          IconButton(
            tooltip: 'Filter by category',
            icon: Badge(
              isLabelVisible: activeCategories.isNotEmpty,
              label: Text('${activeCategories.length}'),
              child: const Icon(Icons.filter_list),
            ),
            onPressed: _openCategoryFilter,
          ),
        ],
      ),
      body: FutureBuilder<List<Transaction>>(
        future: _transactions,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }

          final filtered = _applyFilters(snapshot.data!);
          if (filtered.isEmpty) return _buildEmptyState();

          final grouped = _groupByDate(filtered);
          return ListView(
            children: [
              _buildSummary(filtered),
              for (final entry in grouped.entries) ...[
                _buildDateHeader(entry.key),
                for (final t in entry.value)
                  TransactionRow(
                    transaction: t,
                    onChanged: () => dataVersionNotifier.value++,
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
