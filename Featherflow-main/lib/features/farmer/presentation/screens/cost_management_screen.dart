import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class CostManagementScreen extends StatefulWidget {
  const CostManagementScreen({super.key});

  @override
  State<CostManagementScreen> createState() => _CostManagementScreenState();
}

class _CostManagementScreenState extends State<CostManagementScreen> {
  int _selectedFilter = 0;
  bool _isLoading = true;

  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _revenues = [];
  List<Map<String, dynamic>> _loans = [];
  List<Map<String, dynamic>> _farms = [];
  List<Map<String, dynamic>> _expenseCategories = [];

  static const _filterKeys = ['monthly', 'yearly', 'lifetime'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final filter = _filterKeys[_selectedFilter];
      final results = await Future.wait([
        ApiService.get('/cost/expenses/summary/', params: {'filter': filter}),
        ApiService.get('/cost/expenses/'),
        ApiService.get('/cost/revenues/'),
        ApiService.get('/cost/loans/', params: {'status': 'active'}),
        ApiService.get('/farm/farms/'),
        ApiService.get('/cost/expense-categories/'),
      ]);

      final summary =
          ((results[0].data as Map?)?['data'] as Map<String, dynamic>?) ?? {};
      final expenses = _extractList(results[1]);
      final revenues = _extractList(results[2]);
      final loans = _extractList(results[3]);
      final farms = _extractList(results[4]);
      final cats = _extractList(results[5]);

      if (mounted) {
        setState(() {
          _summary = summary;
          _expenses = expenses;
          _revenues = revenues;
          _loans = loans;
          _farms = farms;
          _expenseCategories = cats;
          _isLoading = false;
        });
      }
    } on DioException {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _extractList(Response res) {
    final raw = res.data as Map?;
    final data = raw?['data'] ?? raw;
    if (data is Map) {
      return (data['results'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (data is List) {
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  // ── Add Expense ───────────────────────────────────────────────────────────────

  Future<void> _showAddExpenseSheet({String? categoryId, String? categoryName}) async {
    if (_farms.isEmpty) {
      _snack('Create a farm first before adding expenses.');
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddExpenseSheet(
        farms: _farms,
        categories: _expenseCategories,
        initialCategoryId: categoryId,
        onSaved: _loadData,
      ),
    );
  }

  // ── Add Revenue ───────────────────────────────────────────────────────────────

  Future<void> _showAddRevenueSheet() async {
    if (_farms.isEmpty) {
      _snack('Create a farm first before adding revenue.');
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddRevenueSheet(
        farms: _farms,
        onSaved: _loadData,
      ),
    );
  }

  // ── Get Loan ──────────────────────────────────────────────────────────────────

  Future<void> _showGetLoanSheet() async {
    if (_farms.isEmpty) {
      _snack('Create a farm first before adding a loan.');
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddLoanSheet(
        farms: _farms,
        onSaved: _loadData,
      ),
    );
  }

  // ── Repay Loan ────────────────────────────────────────────────────────────────

  Future<void> _showRepayLoanSheet() async {
    if (_loans.isEmpty) {
      _snack('No active loans to repay.');
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RepayLoanSheet(
        loans: _loans,
        onSaved: _loadData,
      ),
    );
  }

  // ── Manage category expenses ──────────────────────────────────────────────────

  Future<void> _showManageCategorySheet(String categoryName, List<Map<String, dynamic>> items) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ManageCategorySheet(
        categoryName: categoryName,
        expenses: items,
        onAddExpense: () {
          Navigator.pop(context);
          final cat = _expenseCategories.firstWhere(
            (c) => c['name'] == categoryName,
            orElse: () => {},
          );
          _showAddExpenseSheet(
            categoryId: cat['id']?.toString(),
            categoryName: categoryName,
          );
        },
      ),
    );
  }

  // ── Info dialogs ──────────────────────────────────────────────────────────────

  Future<void> _showInfoDialog(String title, String msg) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title,
            style: const TextStyle(
                color: AppColors.primary, fontWeight: FontWeight.w700)),
        content: Text(msg),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Cost Management',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.home, color: Colors.white),
            onPressed: () => context.go('/farmer'),
            tooltip: 'Home',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopSection(
                      selectedFilter: _selectedFilter,
                      onFilterChanged: (i) {
                        setState(() => _selectedFilter = i);
                        _loadData();
                      },
                      summary: _summary,
                      onAddRevenue: _showAddRevenueSheet,
                    ),
                    _ExpenseSection(
                      expenses: _expenses,
                      onAddExpense: () => _showAddExpenseSheet(),
                      onManageCategory: _showManageCategorySheet,
                    ),
                    _IncomeLoansSection(
                      summary: _summary,
                      loans: _loans,
                      onCashout: () => _showInfoDialog(
                        'Cashout',
                        'Cashout transfers your revenue to your bank account. '
                        'Please contact your bank or use your payment gateway to process this.',
                      ),
                      onGetLoan: _showGetLoanSheet,
                      onRepay: _showRepayLoanSheet,
                      onViewReports: () => _showInfoDialog(
                        'Financial Reports',
                        'Your current summary:\n'
                        '• Revenue: ${_fmtAmt(_toDouble(_summary['totalRevenue']))}\n'
                        '• Expenses: ${_fmtAmt(_toDouble(_summary['totalExpense']))}\n'
                        '• Loans: ${_fmtAmt(_loans.fold(0.0, (s, l) => s + _toDouble(l['amount'])))}\n\n'
                        'Full export feature coming soon.',
                      ),
                      onDownload: () => _showInfoDialog(
                        'Download Report',
                        'PDF/Excel export is coming soon. You can use the summary above to track your finances.',
                      ),
                      onCalculateTax: () => _showInfoDialog(
                        'Tax Calculator',
                        'Tax is calculated at 5% of your net profit (Revenue − Expenses).\n\n'
                        'Estimated due tax: ${_fmtAmt(_toDouble(_summary['dueTax']))}',
                      ),
                      onPayTax: () => _showInfoDialog(
                        'Pay Tax',
                        'Online tax payment integration is coming soon. '
                        'Please pay your due tax of ${_fmtAmt(_toDouble(_summary['dueTax']))} through the National Board of Revenue portal.',
                      ),
                    ),
                    _RecentTransactions(
                      expenses: _expenses,
                      revenues: _revenues,
                      loans: _loans,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

double _toDouble(dynamic v) =>
    v == null ? 0.0 : double.tryParse(v.toString()) ?? 0.0;

String _fmtAmt(double v) {
  if (v >= 1000000) return '৳${(v / 1000000).toStringAsFixed(1)}M';
  if (v >= 1000) return '৳${(v / 1000).toStringAsFixed(0)}K';
  return '৳${v.toStringAsFixed(0)}';
}

String _fmtFull(double v) {
  final s = v.toStringAsFixed(0);
  final buf = StringBuffer('৳');
  int start = s.length % 3;
  if (start > 0) {
    buf.write(s.substring(0, start));
    if (s.length > start) buf.write(',');
  }
  for (int i = start; i < s.length; i += 3) {
    buf.write(s.substring(i, i + 3));
    if (i + 3 < s.length) buf.write(',');
  }
  return buf.toString();
}

String _fmtDateStr(String? raw) {
  if (raw == null || raw.isEmpty) return '--';
  try {
    final d = DateTime.parse(raw);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  } catch (_) {
    return raw;
  }
}

// ── Top Section ───────────────────────────────────────────────────────────────

class _TopSection extends StatelessWidget {
  final int selectedFilter;
  final ValueChanged<int> onFilterChanged;
  final Map<String, dynamic> summary;
  final VoidCallback onAddRevenue;

  const _TopSection({
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.summary,
    required this.onAddRevenue,
  });

  @override
  Widget build(BuildContext context) {
    final totalRevenue = _toDouble(summary['totalRevenue']);

    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FilterTabs(selected: selectedFilter, onChanged: onFilterChanged),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Revenue',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _fmtFull(totalRevenue),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: onAddRevenue,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Revenue'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.black,
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _SummaryGrid(summary: summary),
        ],
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _FilterTabs({required this.selected, required this.onChanged});

  static const _tabs = ['Monthly', 'Yearly', 'Lifetime'];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: AppRadius.smAll,
      ),
      padding: const EdgeInsets.all(AppSpacing.xxs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_tabs.length, (i) {
          final active = i == selected;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: active ? AppColors.secondary : Colors.transparent,
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                _tabs[i],
                style: TextStyle(
                  color: active ? Colors.black : Colors.white70,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final Map<String, dynamic> summary;

  const _SummaryGrid({required this.summary});

  @override
  Widget build(BuildContext context) {
    final totalEarning = _toDouble(summary['totalEarning']);
    final totalExpense = _toDouble(summary['totalExpense']);
    final dueTax = _toDouble(summary['dueTax']);
    final currentLoan = _toDouble(summary['currentLoan']);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Total Earning',
                amount: _fmtAmt(totalEarning),
                badge: null,
                badgeColor: null,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _SummaryCard(
                label: 'Total Expense',
                amount: _fmtAmt(totalExpense),
                badge: null,
                badgeColor: null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Due Tax',
                amount: _fmtAmt(dueTax),
                badge: dueTax > 0 ? '● live' : null,
                badgeColor: AppColors.error,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _SummaryCard(
                label: 'Current Loan',
                amount: _fmtAmt(currentLoan),
                badge: null,
                badgeColor: null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String amount;
  final String? badge;
  final Color? badgeColor;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.badge,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
                color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            amount,
            style: const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          if (badge != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor!.withValues(alpha: 0.2),
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                badge!,
                style: TextStyle(
                    color: badgeColor, fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Expense Section ───────────────────────────────────────────────────────────

class _ExpenseSection extends StatelessWidget {
  final List<Map<String, dynamic>> expenses;
  final VoidCallback onAddExpense;
  final void Function(String catName, List<Map<String, dynamic>> items) onManageCategory;

  const _ExpenseSection({
    required this.expenses,
    required this.onAddExpense,
    required this.onManageCategory,
  });

  Map<String, Map<String, dynamic>> _grouped() {
    final Map<String, Map<String, dynamic>> byCategory = {};
    for (final e in expenses) {
      final cat = e['category_name']?.toString() ?? 'Other';
      if (!byCategory.containsKey(cat)) {
        byCategory[cat] = {'name': cat, 'amount': 0.0, 'items': <Map<String, dynamic>>[]};
      }
      byCategory[cat]!['amount'] =
          (byCategory[cat]!['amount'] as double) + _toDouble(e['amount']);
      (byCategory[cat]!['items'] as List<Map<String, dynamic>>).add(e);
    }
    return byCategory;
  }

  IconData _iconFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('feed')) return Icons.grass_outlined;
    if (n.contains('medicine') || n.contains('vet')) return Icons.medical_services_outlined;
    if (n.contains('labor') || n.contains('worker')) return Icons.people_outline;
    if (n.contains('util') || n.contains('electric')) return Icons.bolt_outlined;
    return Icons.category_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _grouped();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Running Expense Sections',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              TextButton.icon(
                onPressed: onAddExpense,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          grouped.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      children: [
                        const Icon(Icons.receipt_outlined, size: 48, color: Colors.black26),
                        const SizedBox(height: AppSpacing.sm),
                        const Text('No expenses yet', style: TextStyle(color: Colors.black45)),
                        const SizedBox(height: AppSpacing.sm),
                        ElevatedButton.icon(
                          onPressed: onAddExpense,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add First Expense'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 0.88,
                  children: grouped.values
                      .map((item) => _ExpenseCard(
                            icon: _iconFor(item['name'] as String),
                            name: item['name'] as String,
                            amount: _fmtAmt(item['amount'] as double),
                            onManage: () => onManageCategory(
                              item['name'] as String,
                              item['items'] as List<Map<String, dynamic>>,
                            ),
                            onAddPayment: () => onAddExpense(),
                          ))
                      .toList(),
                ),
        ],
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  final IconData icon;
  final String name;
  final String amount;
  final VoidCallback onManage;
  final VoidCallback onAddPayment;

  const _ExpenseCard({
    required this.icon,
    required this.name,
    required this.amount,
    required this.onManage,
    required this.onAddPayment,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: const Color(0xFFDEEAE5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            amount,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: AppColors.primary,
            ),
          ),
          const Text(
            'Total',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onManage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                    minimumSize: const Size(0, 30),
                    textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Manage'),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: ElevatedButton(
                  onPressed: onAddPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                    minimumSize: const Size(0, 30),
                    textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('+ Add'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Income, Loans & Tax Section ───────────────────────────────────────────────

class _IncomeLoansSection extends StatelessWidget {
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> loans;
  final VoidCallback onCashout;
  final VoidCallback onGetLoan;
  final VoidCallback onRepay;
  final VoidCallback onViewReports;
  final VoidCallback onDownload;
  final VoidCallback onCalculateTax;
  final VoidCallback onPayTax;

  const _IncomeLoansSection({
    required this.summary,
    required this.loans,
    required this.onCashout,
    required this.onGetLoan,
    required this.onRepay,
    required this.onViewReports,
    required this.onDownload,
    required this.onCalculateTax,
    required this.onPayTax,
  });

  @override
  Widget build(BuildContext context) {
    final totalRevenue = _toDouble(summary['totalRevenue']);
    final dueTax = _toDouble(summary['dueTax']);
    final activeLoanTotal =
        loans.fold(0.0, (sum, l) => sum + _toDouble(l['amount']));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(color: Color(0xFFDEEAE5)),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Income, Loans & Tax',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _ActionCard(
            icon: Icons.account_balance_wallet_outlined,
            iconColor: AppColors.primary,
            title: 'Total Revenue',
            subtitle: _fmtFull(totalRevenue),
            subtitleColor: AppColors.primary,
            subtitleSize: 16,
            actions: [_FilledBtn(label: 'Cashout', onTap: onCashout)],
          ),
          const SizedBox(height: AppSpacing.sm),
          _ActionCard(
            icon: Icons.savings_outlined,
            iconColor: AppColors.primary,
            title: 'Current Loan',
            subtitle: _fmtAmt(activeLoanTotal),
            subtitleColor: Colors.black87,
            subtitleSize: 18,
            actions: [
              _OutlineBtn(label: 'Get Loan', onTap: onGetLoan),
              const SizedBox(width: AppSpacing.sm),
              _FilledBtn(label: 'Repay', onTap: onRepay),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _TaxCard(
            dueTax: dueTax,
            onCalculateTax: onCalculateTax,
            onPayTax: onPayTax,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ActionCard(
            icon: Icons.bar_chart_outlined,
            iconColor: AppColors.primary,
            title: 'Reports',
            subtitle: 'Financial summary & insights',
            subtitleColor: Colors.grey,
            subtitleSize: 13,
            actions: [
              _OutlineBtn(label: 'View Reports', onTap: onViewReports),
              const SizedBox(width: AppSpacing.sm),
              _FilledBtn(label: 'Download', onTap: onDownload),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final double subtitleSize;
  final List<Widget> actions;

  const _ActionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.subtitleColor,
    required this.subtitleSize,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: const Color(0xFFDEEAE5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: subtitleSize,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class _TaxCard extends StatelessWidget {
  final double dueTax;
  final VoidCallback onCalculateTax;
  final VoidCallback onPayTax;

  const _TaxCard({
    required this.dueTax,
    required this.onCalculateTax,
    required this.onPayTax,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: const Color(0xFFDEEAE5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: AppRadius.smAll,
                ),
                child: const Icon(Icons.receipt_long_outlined,
                    color: AppColors.error, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Text(
                'Tax Calculator',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _fmtAmt(dueTax),
            style: const TextStyle(
                fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.error),
          ),
          const Text(
            'Due Tax',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: _OutlineBtn(label: 'Calculate My Tax', onTap: onCalculateTax)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ElevatedButton(
                  onPressed: onPayTax,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Pay Tax'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilledBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FilledBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

class _OutlineBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _OutlineBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

// ── Recent Transactions ───────────────────────────────────────────────────────

enum _TxStatus { paid, pending, due }

class _TxItem {
  final String date;
  final String section;
  final String description;
  final String status;
  final String amount;
  final _TxStatus statusType;

  const _TxItem({
    required this.date,
    required this.section,
    required this.description,
    required this.status,
    required this.amount,
    required this.statusType,
  });
}

class _RecentTransactions extends StatelessWidget {
  final List<Map<String, dynamic>> expenses;
  final List<Map<String, dynamic>> revenues;
  final List<Map<String, dynamic>> loans;

  const _RecentTransactions({
    required this.expenses,
    required this.revenues,
    required this.loans,
  });

  List<_TxItem> _buildItems() {
    final items = <_TxItem>[];

    for (final e in expenses.take(3)) {
      final statusStr = e['status']?.toString().toLowerCase() ?? '';
      final txStatus = statusStr == 'paid'
          ? _TxStatus.paid
          : statusStr == 'pending'
              ? _TxStatus.pending
              : _TxStatus.due;
      items.add(_TxItem(
        date: _fmtDateStr(e['date']?.toString()),
        section: e['category_name']?.toString() ?? 'Expense',
        description: e['description']?.toString() ?? '--',
        status: _capitalize(statusStr.isEmpty ? 'pending' : statusStr),
        amount: _fmtAmt(_toDouble(e['amount'])),
        statusType: txStatus,
      ));
    }

    for (final r in revenues.take(2)) {
      items.add(_TxItem(
        date: _fmtDateStr(r['date']?.toString()),
        section: 'Revenue',
        description: r['description']?.toString() ??
            r['source']?.toString() ??
            '--',
        status: 'Paid',
        amount: _fmtAmt(_toDouble(r['amount'])),
        statusType: _TxStatus.paid,
      ));
    }

    for (final l in loans.take(2)) {
      final statusStr = l['status']?.toString().toLowerCase() ?? '';
      items.add(_TxItem(
        date: _fmtDateStr(l['date_taken']?.toString()),
        section: 'Loan',
        description: 'Loan – ${l['lender']?.toString() ?? '--'}',
        status: statusStr == 'active' ? 'Due' : _capitalize(statusStr),
        amount: _fmtAmt(_toDouble(l['amount'])),
        statusType: statusStr == 'active' ? _TxStatus.due : _TxStatus.paid,
      ));
    }

    items.sort((a, b) => b.date.compareTo(a.date));
    return items.take(5).toList();
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) {
    final txItems = _buildItems();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Transactions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: const Color(0xFFDEEAE5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: txItems.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Text('No recent transactions',
                        style: TextStyle(color: Colors.black54)),
                  )
                : Column(
                    children: [
                      const _TxHeader(),
                      const Divider(height: 1, color: Color(0xFFDEEAE5)),
                      ...List.generate(
                        txItems.length,
                        (i) => Column(
                          children: [
                            _TxRow(data: txItems[i]),
                            if (i < txItems.length - 1)
                              const Divider(
                                  height: 1, color: Color(0xFFDEEAE5)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TxHeader extends StatelessWidget {
  const _TxHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        color: Color(0xFFF0F7F4),
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 2, child: _TxHeaderCell('Date')),
          Expanded(flex: 2, child: _TxHeaderCell('Section')),
          Expanded(flex: 3, child: _TxHeaderCell('Description')),
          Expanded(flex: 2, child: _TxHeaderCell('Status')),
          Expanded(flex: 2, child: _TxHeaderCell('Amount')),
        ],
      ),
    );
  }
}

class _TxHeaderCell extends StatelessWidget {
  final String text;

  const _TxHeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
    );
  }
}

class _TxRow extends StatelessWidget {
  final _TxItem data;

  const _TxRow({required this.data});

  Color get _statusColor {
    switch (data.statusType) {
      case _TxStatus.paid:
        return AppColors.secondary;
      case _TxStatus.pending:
        return Colors.orange;
      case _TxStatus.due:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(data.date,
                style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ),
          Expanded(
            flex: 2,
            child: Text(data.section,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87)),
          ),
          Expanded(
            flex: 3,
            child: Text(data.description,
                style:
                    const TextStyle(fontSize: 11, color: Colors.black54)),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                data.status,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              data.amount,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared Sheet Helpers ──────────────────────────────────────────────────────

class _SheetContainer extends StatelessWidget {
  final String title;
  final Widget child;

  const _SheetContainer({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(child: SingleChildScrollView(child: child)),
        ],
      ),
    );
  }
}

InputDecoration _inputDeco(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFDEEAE5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFDEEAE5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      filled: true,
      fillColor: const Color(0xFFF8FDFB),
    );

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87)),
      );
}

Widget _errorBanner(String msg) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(msg, style: const TextStyle(color: AppColors.error, fontSize: 13)),
    );

// ── Add Expense Sheet ─────────────────────────────────────────────────────────

class _AddExpenseSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final List<Map<String, dynamic>> categories;
  final String? initialCategoryId;
  final VoidCallback onSaved;

  const _AddExpenseSheet({
    required this.farms,
    required this.categories,
    required this.onSaved,
    this.initialCategoryId,
  });

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String? _farmId;
  String? _categoryId;
  DateTime _date = DateTime.now();
  String _status = 'Pending';
  bool _saving = false;
  String? _error;

  static const _statuses = ['Pending', 'Paid', 'Overdue'];

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) _farmId = widget.farms.first['id']?.toString();
    _categoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_farmId == null) { setState(() => _error = 'Select a farm.'); return; }
    if (_categoryId == null) { setState(() => _error = 'Select a category.'); return; }

    setState(() { _saving = true; _error = null; });
    try {
      await ApiService.post('/cost/expenses/', data: {
        'farm': _farmId,
        'category': _categoryId,
        'date': _fmtDateStr(_date.toIso8601String()),
        'amount': double.parse(_amountCtrl.text.trim()),
        'status': _status,
        if (_descCtrl.text.isNotEmpty) 'description': _descCtrl.text.trim(),
      });
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Failed to save.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Add Expense',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) _errorBanner(_error!),
              if (widget.farms.length > 1) ...[
                const _FieldLabel('Farm'),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _farmId,
                  decoration: _inputDeco('Select farm'),
                  items: widget.farms
                      .map((f) => DropdownMenuItem(
                            value: f['id']?.toString(),
                            child: Text(f['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _farmId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Category *'),
              DropdownButtonFormField<String>(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                value: _categoryId,
                decoration: _inputDeco('Select category'),
                items: widget.categories
                    .map((c) => DropdownMenuItem(
                          value: c['id']?.toString(),
                          child: Text(c['name']?.toString() ?? ''),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Amount (৳) *'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _amountCtrl,
                decoration: _inputDeco('e.g. 5000'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (double.tryParse(v.trim()) == null) return 'Invalid number';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Date *'),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFDEEAE5)),
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xFFF8FDFB),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(_fmtDateStr(_date.toIso8601String()),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Status'),
              DropdownButtonFormField<String>(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                value: _status,
                decoration: _inputDeco('Select status'),
                items: _statuses
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _status = v ?? _status),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Description'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _descCtrl,
                decoration: _inputDeco('Optional description'),
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Save Expense',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Add Revenue Sheet ─────────────────────────────────────────────────────────

class _AddRevenueSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final VoidCallback onSaved;

  const _AddRevenueSheet({required this.farms, required this.onSaved});

  @override
  State<_AddRevenueSheet> createState() => _AddRevenueSheetState();
}

class _AddRevenueSheetState extends State<_AddRevenueSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String? _farmId;
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) _farmId = widget.farms.first['id']?.toString();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _sourceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_farmId == null) { setState(() => _error = 'Select a farm.'); return; }

    setState(() { _saving = true; _error = null; });
    try {
      await ApiService.post('/cost/revenues/', data: {
        'farm': _farmId,
        'date': _fmtDateStr(_date.toIso8601String()),
        'amount': double.parse(_amountCtrl.text.trim()),
        if (_sourceCtrl.text.isNotEmpty) 'source': _sourceCtrl.text.trim(),
        if (_descCtrl.text.isNotEmpty) 'description': _descCtrl.text.trim(),
      });
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Failed to save.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Add Revenue',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) _errorBanner(_error!),
              if (widget.farms.length > 1) ...[
                const _FieldLabel('Farm'),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _farmId,
                  decoration: _inputDeco('Select farm'),
                  items: widget.farms
                      .map((f) => DropdownMenuItem(
                            value: f['id']?.toString(),
                            child: Text(f['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _farmId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Amount (৳) *'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _amountCtrl,
                decoration: _inputDeco('e.g. 50000'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (double.tryParse(v.trim()) == null) return 'Invalid number';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Date *'),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFDEEAE5)),
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xFFF8FDFB),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(_fmtDateStr(_date.toIso8601String()),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Source'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _sourceCtrl,
                decoration: _inputDeco('e.g. Egg sales, Chicken sales'),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Description'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _descCtrl,
                decoration: _inputDeco('Optional notes'),
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Save Revenue',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Add Loan Sheet ────────────────────────────────────────────────────────────

class _AddLoanSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final VoidCallback onSaved;

  const _AddLoanSheet({required this.farms, required this.onSaved});

  @override
  State<_AddLoanSheet> createState() => _AddLoanSheetState();
}

class _AddLoanSheetState extends State<_AddLoanSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _lenderCtrl = TextEditingController();

  String? _farmId;
  DateTime _dateTaken = DateTime.now();
  DateTime? _dueDate;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) _farmId = widget.farms.first['id']?.toString();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _lenderCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isDue) async {
    final initial = isDue ? (_dueDate ?? DateTime.now()) : _dateTaken;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isDue) {
          _dueDate = picked;
        } else {
          _dateTaken = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_farmId == null) { setState(() => _error = 'Select a farm.'); return; }

    setState(() { _saving = true; _error = null; });
    try {
      await ApiService.post('/cost/loans/', data: {
        'farm': _farmId,
        'amount': double.parse(_amountCtrl.text.trim()),
        'lender': _lenderCtrl.text.trim(),
        'date_taken': _fmtDateStr(_dateTaken.toIso8601String()),
        if (_dueDate != null) 'due_date': _fmtDateStr(_dueDate!.toIso8601String()),
        'status': 'active',
      });
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ?? 'Failed to save.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Get Loan',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) _errorBanner(_error!),
              if (widget.farms.length > 1) ...[
                const _FieldLabel('Farm'),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _farmId,
                  decoration: _inputDeco('Select farm'),
                  items: widget.farms
                      .map((f) => DropdownMenuItem(
                            value: f['id']?.toString(),
                            child: Text(f['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _farmId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Lender Name *'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _lenderCtrl,
                decoration: _inputDeco('e.g. Bank / Person name'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Amount (৳) *'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _amountCtrl,
                decoration: _inputDeco('e.g. 100000'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (double.tryParse(v.trim()) == null) return 'Invalid number';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Date Taken *'),
                        GestureDetector(
                          onTap: () => _pickDate(false),
                          child: _DateBox(_fmtDateStr(_dateTaken.toIso8601String())),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Due Date'),
                        GestureDetector(
                          onTap: () => _pickDate(true),
                          child: _DateBox(
                            _dueDate != null
                                ? _fmtDateStr(_dueDate!.toIso8601String())
                                : 'Select date',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Save Loan',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  final String text;
  const _DateBox(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFDEEAE5)),
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFFF8FDFB),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
              child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

// ── Repay Loan Sheet ──────────────────────────────────────────────────────────

class _RepayLoanSheet extends StatefulWidget {
  final List<Map<String, dynamic>> loans;
  final VoidCallback onSaved;

  const _RepayLoanSheet({required this.loans, required this.onSaved});

  @override
  State<_RepayLoanSheet> createState() => _RepayLoanSheetState();
}

class _RepayLoanSheetState extends State<_RepayLoanSheet> {
  String? _selectedLoanId;
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_selectedLoanId == null) {
      setState(() => _error = 'Select a loan to repay.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await ApiService.patch('/cost/loans/$_selectedLoanId/', data: {'status': 'paid'});
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ?? 'Failed to update.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Repay Loan',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null) _errorBanner(_error!),
            const Text('Select loan to mark as repaid:',
                style: TextStyle(fontSize: 14, color: Colors.black54)),
            const SizedBox(height: AppSpacing.sm),
            ...widget.loans.map((l) {
              final id = l['id']?.toString();
              final isSelected = _selectedLoanId == id;
              return GestureDetector(
                onTap: () => setState(() => _selectedLoanId = id),
                child: Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : const Color(0xFFDEEAE5),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Radio<String>(
                        value: id ?? '',
                        groupValue: _selectedLoanId,
                        onChanged: (v) => setState(() => _selectedLoanId = v),
                        activeColor: AppColors.primary,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l['lender']?.toString() ?? 'Unknown Lender',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14)),
                            Text(
                              '${_fmtAmt(_toDouble(l['amount']))} • Taken: ${_fmtDateStr(l['date_taken']?.toString())}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54),
                            ),
                            if (l['due_date'] != null)
                              Text(
                                'Due: ${_fmtDateStr(l['due_date']?.toString())}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.error),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 20, width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Mark as Repaid',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

// ── Manage Category Sheet ─────────────────────────────────────────────────────

class _ManageCategorySheet extends StatelessWidget {
  final String categoryName;
  final List<Map<String, dynamic>> expenses;
  final VoidCallback onAddExpense;

  const _ManageCategorySheet({
    required this.categoryName,
    required this.expenses,
    required this.onAddExpense,
  });

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: categoryName,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${expenses.length} expense${expenses.length == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
                ElevatedButton.icon(
                  onPressed: onAddExpense,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Expense'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (expenses.isEmpty)
              const Text('No expenses in this category.',
                  style: TextStyle(color: Colors.black54))
            else
              ...expenses.map((e) {
                final status = e['status']?.toString() ?? 'Pending';
                final statusColor = status == 'Paid'
                    ? AppColors.secondary
                    : status == 'Overdue'
                        ? AppColors.error
                        : Colors.orange;
                return Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: const Color(0xFFDEEAE5)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e['description']?.toString() ?? '—',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            Text(
                              _fmtDateStr(e['date']?.toString()),
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _fmtAmt(_toDouble(e['amount'])),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.primary),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: AppRadius.smAll,
                            ),
                            child: Text(
                              status,
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
