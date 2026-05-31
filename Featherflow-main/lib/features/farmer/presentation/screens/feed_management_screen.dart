import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class FeedManagementScreen extends StatefulWidget {
  const FeedManagementScreen({super.key});

  @override
  State<FeedManagementScreen> createState() => _FeedManagementScreenState();
}

class _FeedManagementScreenState extends State<FeedManagementScreen> {
  bool _isLoading = true;

  List<Map<String, dynamic>> _stocks = [];
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _purchaseOrders = [];
  List<Map<String, dynamic>> _feedTypes = [];
  List<Map<String, dynamic>> _farms = [];
  List<Map<String, dynamic>> _batches = [];
  double _dailyConsumptionKg = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiService.get('/feed/feed-stocks/'),
        ApiService.get('/feed/feed-schedules/'),
        ApiService.get('/feed/suppliers/'),
        ApiService.get('/feed/purchase-orders/'),
        ApiService.get('/feed/consumption-logs/'),
        ApiService.get('/feed/feed-types/'),
        ApiService.get('/farm/farms/'),
        ApiService.get('/farm/batches/'),
      ]);

      final stocks = _extract(results[0]);
      final schedules = _extract(results[1]);
      final suppliers = _extract(results[2]);
      final orders = _extract(results[3]);
      final consumptionLogs = _extract(results[4]);
      final feedTypes = _extract(results[5]);
      final farms = _extract(results[6]);
      final batches = _extract(results[7]);

      final today = DateTime.now();
      final dailyConsumed = consumptionLogs
          .where((log) {
            final dateStr = log['date']?.toString() ?? '';
            if (dateStr.isEmpty) return false;
            try {
              final d = DateTime.parse(dateStr);
              return d.year == today.year &&
                  d.month == today.month &&
                  d.day == today.day;
            } catch (_) {
              return false;
            }
          })
          .fold(0.0, (sum, log) => sum + _toDouble(log['consumed_kg']));

      if (mounted) {
        setState(() {
          _stocks = stocks;
          _schedules = schedules;
          _suppliers = suppliers;
          _purchaseOrders = orders;
          _dailyConsumptionKg = dailyConsumed;
          _feedTypes = feedTypes;
          _farms = farms;
          _batches = batches;
          _isLoading = false;
        });
      }
    } on DioException {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _extract(Response res) {
    final raw = res.data as Map?;
    final data = raw?['data'] ?? raw;
    if (data is Map) {
      return List<Map<String, dynamic>>.from(
          (data['results'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)));
    }
    if (data is List) {
      return List<Map<String, dynamic>>.from(
          data.map((e) => Map<String, dynamic>.from(e as Map)));
    }
    return [];
  }

  // ── Actions ─────────────────────────────────────────────────────────────────

  Future<void> _showAddPurchaseSheet({Map<String, dynamic>? prefillSupplier}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddPurchaseSheet(
        farms: _farms,
        feedTypes: _feedTypes,
        suppliers: _suppliers,
        prefillSupplier: prefillSupplier,
        onSaved: _loadData,
      ),
    );
  }

  Future<void> _showAddStockSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddStockSheet(
        farms: _farms,
        feedTypes: _feedTypes,
        onSaved: _loadData,
      ),
    );
  }

  Future<void> _showLogConsumptionSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LogConsumptionSheet(
        batches: _batches,
        feedTypes: _feedTypes,
        onSaved: _loadData,
      ),
    );
  }

  Future<void> _showAddSupplierSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddSupplierSheet(
        farms: _farms,
        onSaved: _loadData,
      ),
    );
  }

  Future<void> _showEditScheduleSheet([Map<String, dynamic>? schedule]) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditScheduleSheet(
        farms: _farms,
        feedTypes: _feedTypes,
        existing: schedule,
        onSaved: _loadData,
      ),
    );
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
          'Feed Management',
          style: TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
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
              child: _buildBody(),
            ),
    );
  }

  Widget _buildBody() {
    final totalStockKg =
        _stocks.fold(0.0, (sum, s) => sum + _toDouble(s['quantity_kg']));
    final daysRemaining = _dailyConsumptionKg > 0
        ? (totalStockKg / _dailyConsumptionKg).floor()
        : 0;

    final now = DateTime.now();
    final monthlyCost = _purchaseOrders
        .where((o) {
          final dateStr = o['ordered_at']?.toString() ?? '';
          if (dateStr.isEmpty) return false;
          try {
            final d = DateTime.parse(dateStr);
            return d.year == now.year && d.month == now.month;
          } catch (_) {
            return false;
          }
        })
        .fold(0.0, (sum, o) => sum + _toDouble(o['total_cost']));

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryRow(
            totalStockKg: totalStockKg,
            dailyConsumptionKg: _dailyConsumptionKg,
            daysRemaining: daysRemaining,
            monthlyCost: monthlyCost,
          ),
          const SizedBox(height: AppSpacing.md),
          _StockSection(stocks: _stocks),
          const SizedBox(height: AppSpacing.md),
          // Action buttons row
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _showAddStockSheet,
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: const Text('Add Stock'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _showLogConsumptionSheet,
                  icon: const Icon(Icons.local_dining_outlined, size: 18),
                  label: const Text('Log Consumption'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showAddPurchaseSheet,
              icon: const Icon(Icons.add_shopping_cart, size: 20),
              label: const Text('Add Feed Purchase'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _FeedScheduleSection(
            schedules: _schedules,
            onEditSchedule: _showEditScheduleSheet,
            onAddSchedule: () => _showEditScheduleSheet(null),
          ),
          const SizedBox(height: AppSpacing.md),
          _SupplierSection(
            suppliers: _suppliers,
            onOrderNow: (s) => _showAddPurchaseSheet(prefillSupplier: s),
            onAddSupplier: _showAddSupplierSheet,
          ),
          const SizedBox(height: AppSpacing.md),
          _FeedHistorySection(orders: _purchaseOrders),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

double _toDouble(dynamic v) =>
    v == null ? 0.0 : double.tryParse(v.toString()) ?? 0.0;

String _fmtKg(double v) => '${v.toStringAsFixed(0)} kg';

String _fmtCost(double v) {
  if (v >= 1000000) return '৳${(v / 1000000).toStringAsFixed(1)}M';
  if (v >= 1000) return '৳${(v / 1000).toStringAsFixed(0)}K';
  return '৳${v.toStringAsFixed(0)}';
}

String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// ── Summary Row ───────────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final double totalStockKg;
  final double dailyConsumptionKg;
  final int daysRemaining;
  final double monthlyCost;

  const _SummaryRow({
    required this.totalStockKg,
    required this.dailyConsumptionKg,
    required this.daysRemaining,
    required this.monthlyCost,
  });

  @override
  Widget build(BuildContext context) {
    final isLow = daysRemaining > 0 && daysRemaining <= 14;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.sm,
      mainAxisSpacing: AppSpacing.sm,
      childAspectRatio: 1.7,
      children: [
        _SummaryCard(
          icon: Icons.inventory_2_outlined,
          label: 'Total Feed Stock',
          value: _fmtKg(totalStockKg),
          valueColor: Colors.black87,
        ),
        _SummaryCard(
          icon: Icons.local_dining_outlined,
          label: 'Daily Consumption',
          value: _fmtKg(dailyConsumptionKg),
          valueColor: Colors.black87,
        ),
        _SummaryCard(
          icon: Icons.hourglass_bottom_outlined,
          label: 'Days Remaining',
          value: daysRemaining > 0 ? '$daysRemaining days' : '--',
          valueColor: isLow ? Colors.orange : Colors.black87,
          badge: isLow ? 'Low Stock' : null,
          badgeColor: isLow ? Colors.orange : null,
        ),
        _SummaryCard(
          icon: Icons.payments_outlined,
          label: 'Monthly Cost',
          value: _fmtCost(monthlyCost),
          valueColor: AppColors.primary,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;
  final String? badge;
  final Color? badgeColor;

  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
    this.badge,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: AppColors.primary, size: 18),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor!.withValues(alpha: 0.12),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: badgeColor),
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: valueColor),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Stock Section ─────────────────────────────────────────────────────────────

class _StockSection extends StatelessWidget {
  final List<Map<String, dynamic>> stocks;

  const _StockSection({required this.stocks});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Current Stock',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87),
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
          child: stocks.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No stock records',
                      style: TextStyle(color: Colors.black54)),
                )
              : Column(
                  children: [
                    const _StockTableHeader(),
                    const Divider(height: 1, color: Color(0xFFDEEAE5)),
                    ...List.generate(
                      stocks.length,
                      (i) => Column(
                        children: [
                          _StockRow(stock: stocks[i]),
                          if (i < stocks.length - 1)
                            const Divider(height: 1, color: Color(0xFFDEEAE5)),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _StockTableHeader extends StatelessWidget {
  const _StockTableHeader();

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
          Expanded(flex: 3, child: _HCell('Feed Type')),
          Expanded(flex: 2, child: _HCell('Qty')),
          Expanded(flex: 2, child: _HCell('Unit Cost')),
          Expanded(flex: 2, child: _HCell('Total')),
          Expanded(flex: 2, child: _HCell('Status')),
        ],
      ),
    );
  }
}

class _HCell extends StatelessWidget {
  final String text;

  const _HCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.primary),
    );
  }
}

class _StockRow extends StatelessWidget {
  final Map<String, dynamic> stock;

  const _StockRow({required this.stock});

  @override
  Widget build(BuildContext context) {
    final type = stock['feed_type_name']?.toString() ?? '--';
    final qty = _toDouble(stock['quantity_kg']);
    final unitPrice = _toDouble(stock['unit_price']);
    final total = qty * unitPrice;
    final status = stock['status']?.toString() ?? 'active';
    final isLow = status.toLowerCase().contains('low') ||
        status.toLowerCase() == 'critical';
    final statusColor = isLow ? AppColors.error : AppColors.secondary;
    final statusLabel = isLow ? 'Low' : 'Good';

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              type,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(_fmtKg(qty),
                style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ),
          Expanded(
            flex: 2,
            child: Text(
              unitPrice > 0 ? '৳${unitPrice.toStringAsFixed(0)}/kg' : '--',
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              total > 0 ? _fmtCost(total) : '--',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Feed Schedule Section ─────────────────────────────────────────────────────

class _FeedScheduleSection extends StatelessWidget {
  final List<Map<String, dynamic>> schedules;
  final VoidCallback onAddSchedule;
  final void Function(Map<String, dynamic>) onEditSchedule;

  const _FeedScheduleSection({
    required this.schedules,
    required this.onAddSchedule,
    required this.onEditSchedule,
  });

  @override
  Widget build(BuildContext context) {
    final display = schedules.take(2).toList();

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
              const Icon(Icons.schedule_outlined,
                  color: AppColors.primary, size: 20),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text(
                  'Feed Schedule',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87),
                ),
              ),
              TextButton.icon(
                onPressed: onAddSchedule,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (display.isEmpty)
            const Text('No schedules',
                style: TextStyle(color: Colors.black54))
          else
            ...List.generate(display.length, (i) {
              final s = display[i];
              final label = s['feed_type_name']?.toString() ??
                  s['notes']?.toString() ??
                  'Feeding ${i + 1}';
              final amtKg = _toDouble(s['amount_kg']);
              final icon =
                  i == 0 ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined;
              final iconColor = i == 0 ? Colors.orange : AppColors.primary;
              final dateStr = s['scheduled_date']?.toString() ?? '';

              return Column(
                children: [
                  GestureDetector(
                    onTap: () => onEditSchedule(s),
                    child: _ScheduleItem(
                      icon: icon,
                      iconColor: iconColor,
                      time: dateStr.isNotEmpty ? dateStr : '--',
                      label: label,
                      qty: _fmtKg(amtKg),
                    ),
                  ),
                  if (i < display.length - 1) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const Divider(color: Color(0xFFDEEAE5)),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              );
            }),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: schedules.isNotEmpty ? () => onEditSchedule(schedules.first) : onAddSchedule,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: Text(schedules.isEmpty ? 'Add Schedule' : 'Edit Schedule'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
              textStyle:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String time;
  final String label;
  final String qty;

  const _ScheduleItem({
    required this.icon,
    required this.iconColor,
    required this.time,
    required this.label,
    required this.qty,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87),
              ),
              Text(
                time,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: AppRadius.smAll,
          ),
          child: Text(
            qty,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}

// ── Supplier Section ──────────────────────────────────────────────────────────

class _SupplierSection extends StatelessWidget {
  final List<Map<String, dynamic>> suppliers;
  final void Function(Map<String, dynamic>?) onOrderNow;
  final VoidCallback onAddSupplier;

  const _SupplierSection({
    required this.suppliers,
    required this.onOrderNow,
    required this.onAddSupplier,
  });

  @override
  Widget build(BuildContext context) {
    final supplier = suppliers.isNotEmpty ? suppliers.first : null;
    final name = supplier?['name']?.toString() ?? '--';
    final phone = supplier?['phone']?.toString() ?? '--';
    final lastDelivery = supplier?['last_delivery_date']?.toString() ?? '--';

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
              const Icon(Icons.storefront_outlined,
                  color: AppColors.primary, size: 20),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text(
                  'Supplier',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87),
                ),
              ),
              TextButton.icon(
                onPressed: onAddSupplier,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (supplier == null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text('No supplier added yet',
                  style: const TextStyle(color: Colors.black54)),
            )
          else ...[
            _SupplierInfoRow(icon: Icons.business_outlined, label: name),
            const SizedBox(height: AppSpacing.xs),
            _SupplierInfoRow(icon: Icons.phone_outlined, label: phone),
            const SizedBox(height: AppSpacing.xs),
            _SupplierInfoRow(
              icon: Icons.local_shipping_outlined,
              label: lastDelivery != '--'
                  ? 'Last delivery: $lastDelivery'
                  : 'No delivery recorded',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (suppliers.length > 1) ...[
            ...suppliers.skip(1).take(2).map((s) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _SupplierInfoRow(
                icon: Icons.storefront_outlined,
                label: s['name']?.toString() ?? '--',
              ),
            )),
            const SizedBox(height: AppSpacing.sm),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => onOrderNow(supplier),
              icon: const Icon(Icons.shopping_cart_outlined, size: 16),
              label: const Text('Order Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.smAll),
                textStyle: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupplierInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SupplierInfoRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: AppSpacing.sm),
        Text(label,
            style: const TextStyle(fontSize: 13, color: Colors.black87)),
      ],
    );
  }
}

// ── Feed History Section ──────────────────────────────────────────────────────

class _FeedHistorySection extends StatelessWidget {
  final List<Map<String, dynamic>> orders;

  const _FeedHistorySection({required this.orders});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Feed History',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87),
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
          child: orders.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No purchase history',
                      style: TextStyle(color: Colors.black54)),
                )
              : Column(
                  children: [
                    const _HistoryTableHeader(),
                    const Divider(height: 1, color: Color(0xFFDEEAE5)),
                    ...List.generate(
                      orders.length,
                      (i) => Column(
                        children: [
                          _HistoryRow(order: orders[i]),
                          if (i < orders.length - 1)
                            const Divider(
                                height: 1, color: Color(0xFFDEEAE5)),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _HistoryTableHeader extends StatelessWidget {
  const _HistoryTableHeader();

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
          Expanded(flex: 2, child: _HCell('Date')),
          Expanded(flex: 3, child: _HCell('Type')),
          Expanded(flex: 2, child: _HCell('Qty')),
          Expanded(flex: 2, child: _HCell('Cost')),
          Expanded(flex: 3, child: _HCell('Supplier')),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Map<String, dynamic> order;

  const _HistoryRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final rawDate = order['ordered_at']?.toString() ?? '';
    String date = '--';
    if (rawDate.isNotEmpty) {
      try {
        final d = DateTime.parse(rawDate);
        date =
            '${d.day.toString().padLeft(2, '0')} ${_monthName(d.month)} ${d.year}';
      } catch (_) {
        date = rawDate;
      }
    }
    final type = order['feed_type_name']?.toString() ?? '--';
    final qty = _toDouble(order['quantity_kg']);
    final cost = _toDouble(order['total_cost']);
    final supplier = order['supplier_name']?.toString() ?? '--';

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(date,
                style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ),
          Expanded(
            flex: 3,
            child: Text(
              type,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(_fmtKg(qty),
                style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ),
          Expanded(
            flex: 2,
            child: Text(
              cost > 0 ? _fmtCost(cost) : '--',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(supplier,
                style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ),
        ],
      ),
    );
  }

  String _monthName(int m) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[m - 1];
  }
}

// ── Shared Sheet Widgets ──────────────────────────────────────────────────────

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
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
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

// ── Add Purchase Order Sheet ──────────────────────────────────────────────────

class _AddPurchaseSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final List<Map<String, dynamic>> feedTypes;
  final List<Map<String, dynamic>> suppliers;
  final Map<String, dynamic>? prefillSupplier;
  final VoidCallback onSaved;

  const _AddPurchaseSheet({
    required this.farms,
    required this.feedTypes,
    required this.suppliers,
    required this.onSaved,
    this.prefillSupplier,
  });

  @override
  State<_AddPurchaseSheet> createState() => _AddPurchaseSheetState();
}

class _AddPurchaseSheetState extends State<_AddPurchaseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();
  final _unitPriceCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _farmId;
  String? _feedTypeId;
  DateTime _orderedAt = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) _farmId = widget.farms.first['id']?.toString();
    if (widget.prefillSupplier != null) {
      _supplierCtrl.text = widget.prefillSupplier!['name']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _unitPriceCtrl.dispose();
    _supplierCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _orderedAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _orderedAt = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_farmId == null) {
      setState(() => _error = 'Please select a farm.');
      return;
    }
    if (_feedTypeId == null) {
      setState(() => _error = 'Please select a feed type.');
      return;
    }

    setState(() { _saving = true; _error = null; });
    try {
      final qty = double.parse(_qtyCtrl.text.trim());
      final unitPrice = double.parse(_unitPriceCtrl.text.trim());
      await ApiService.post('/feed/purchase-orders/', data: {
        'farm': _farmId,
        'feed_type': _feedTypeId,
        'quantity_kg': qty,
        'unit_price': unitPrice,
        'total_cost': qty * unitPrice,
        'supplier_name': _supplierCtrl.text.trim(),
        'ordered_at': _fmtDate(_orderedAt),
        if (_notesCtrl.text.isNotEmpty) 'notes': _notesCtrl.text.trim(),
      });
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Failed to save. Please try again.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Add Feed Purchase',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (widget.farms.length > 1) ...[
                const _FieldLabel('Farm'),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _farmId,
                  decoration: _inputDeco('Select farm'),
                  items: widget.farms
                      .map((f) => DropdownMenuItem<String>(
                            value: f['id']?.toString(),
                            child: Text(f['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _farmId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Feed Type *'),
              DropdownButtonFormField<String>(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                value: _feedTypeId,
                decoration: _inputDeco('Select feed type'),
                items: widget.feedTypes
                    .map((t) => DropdownMenuItem<String>(
                          value: t['id']?.toString(),
                          child: Text(t['name']?.toString() ?? ''),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _feedTypeId = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Quantity (kg) *'),
                        TextFormField(
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          controller: _qtyCtrl,
                          decoration: _inputDeco('e.g. 500'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            if (double.tryParse(v.trim()) == null) return 'Invalid number';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Unit Price (৳/kg) *'),
                        TextFormField(
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          controller: _unitPriceCtrl,
                          decoration: _inputDeco('e.g. 45'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            if (double.tryParse(v.trim()) == null) return 'Invalid number';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Supplier Name'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _supplierCtrl,
                decoration: _inputDeco('e.g. Rahman Feed Store'),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Order Date *'),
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
                      Text(_fmtDate(_orderedAt),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Notes'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _notesCtrl,
                decoration: _inputDeco('Optional notes'),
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
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Save Purchase',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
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

// ── Add Stock Sheet ───────────────────────────────────────────────────────────

class _AddStockSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final List<Map<String, dynamic>> feedTypes;
  final VoidCallback onSaved;

  const _AddStockSheet({
    required this.farms,
    required this.feedTypes,
    required this.onSaved,
  });

  @override
  State<_AddStockSheet> createState() => _AddStockSheetState();
}

class _AddStockSheetState extends State<_AddStockSheet> {
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();
  final _unitPriceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _farmId;
  String? _feedTypeId;
  DateTime _receivedDate = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) _farmId = widget.farms.first['id']?.toString();
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _unitPriceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _receivedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _receivedDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_farmId == null) { setState(() => _error = 'Please select a farm.'); return; }
    if (_feedTypeId == null) { setState(() => _error = 'Please select a feed type.'); return; }

    setState(() { _saving = true; _error = null; });
    try {
      await ApiService.post('/feed/feed-stocks/', data: {
        'farm': _farmId,
        'feed_type': _feedTypeId,
        'quantity_kg': double.parse(_qtyCtrl.text.trim()),
        if (_unitPriceCtrl.text.isNotEmpty)
          'unit_price': double.parse(_unitPriceCtrl.text.trim()),
        'received_date': _fmtDate(_receivedDate),
        if (_notesCtrl.text.isNotEmpty) 'notes': _notesCtrl.text.trim(),
      });
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Failed to save. Please try again.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Add Feed Stock',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (widget.farms.length > 1) ...[
                const _FieldLabel('Farm'),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _farmId,
                  decoration: _inputDeco('Select farm'),
                  items: widget.farms
                      .map((f) => DropdownMenuItem<String>(
                            value: f['id']?.toString(),
                            child: Text(f['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _farmId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Feed Type *'),
              DropdownButtonFormField<String>(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                value: _feedTypeId,
                decoration: _inputDeco('Select feed type'),
                items: widget.feedTypes
                    .map((t) => DropdownMenuItem<String>(
                          value: t['id']?.toString(),
                          child: Text(t['name']?.toString() ?? ''),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _feedTypeId = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Quantity (kg) *'),
                        TextFormField(
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          controller: _qtyCtrl,
                          decoration: _inputDeco('e.g. 1000'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            if (double.tryParse(v.trim()) == null) return 'Invalid';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Unit Price (৳/kg)'),
                        TextFormField(
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          controller: _unitPriceCtrl,
                          decoration: _inputDeco('e.g. 45'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Received Date *'),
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
                      Text(_fmtDate(_receivedDate),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Notes'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _notesCtrl,
                decoration: _inputDeco('Optional notes'),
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
                      : const Text('Save Stock',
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

// ── Log Consumption Sheet ─────────────────────────────────────────────────────

class _LogConsumptionSheet extends StatefulWidget {
  final List<Map<String, dynamic>> batches;
  final List<Map<String, dynamic>> feedTypes;
  final VoidCallback onSaved;

  const _LogConsumptionSheet({
    required this.batches,
    required this.feedTypes,
    required this.onSaved,
  });

  @override
  State<_LogConsumptionSheet> createState() => _LogConsumptionSheetState();
}

class _LogConsumptionSheetState extends State<_LogConsumptionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _consumedCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  String? _batchId;
  String? _feedTypeId;
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.batches.isNotEmpty) _batchId = widget.batches.first['id']?.toString();
  }

  @override
  void dispose() {
    _consumedCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_batchId == null) { setState(() => _error = 'Please select a batch.'); return; }
    if (_feedTypeId == null) { setState(() => _error = 'Please select a feed type.'); return; }

    setState(() { _saving = true; _error = null; });
    try {
      await ApiService.post('/feed/consumption-logs/', data: {
        'batch': _batchId,
        'feed_type': _feedTypeId,
        'date': _fmtDate(_date),
        'consumed_kg': double.parse(_consumedCtrl.text.trim()),
        if (_remarksCtrl.text.isNotEmpty) 'remarks': _remarksCtrl.text.trim(),
      });
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Failed to save. Please try again.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Log Consumption',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Batch *'),
              widget.batches.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.md),
                      child: Text('No batches found.',
                          style: TextStyle(color: Colors.black54)),
                    )
                  : DropdownButtonFormField<String>(
                      value: _batchId,
                      decoration: _inputDeco('Select batch'),
                      items: widget.batches
                          .map((b) => DropdownMenuItem<String>(
                                value: b['id']?.toString(),
                                child: Text(b['batch_number']?.toString() ?? ''),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _batchId = v),
                      validator: (v) => v == null ? 'Required' : null,
                    ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Feed Type *'),
              DropdownButtonFormField<String>(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                value: _feedTypeId,
                decoration: _inputDeco('Select feed type'),
                items: widget.feedTypes
                    .map((t) => DropdownMenuItem<String>(
                          value: t['id']?.toString(),
                          child: Text(t['name']?.toString() ?? ''),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _feedTypeId = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Consumed (kg) *'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _consumedCtrl,
                decoration: _inputDeco('e.g. 120'),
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
                      Text(_fmtDate(_date), style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Remarks'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _remarksCtrl,
                decoration: _inputDeco('Optional remarks'),
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.black54))
                      : const Text('Log Consumption',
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

// ── Add Supplier Sheet ────────────────────────────────────────────────────────

class _AddSupplierSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final VoidCallback onSaved;

  const _AddSupplierSheet({required this.farms, required this.onSaved});

  @override
  State<_AddSupplierSheet> createState() => _AddSupplierSheetState();
}

class _AddSupplierSheetState extends State<_AddSupplierSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String? _farmId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) _farmId = widget.farms.first['id']?.toString();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_farmId == null) { setState(() => _error = 'Please select a farm.'); return; }

    setState(() { _saving = true; _error = null; });
    try {
      await ApiService.post('/feed/suppliers/', data: {
        'farm': _farmId,
        'name': _nameCtrl.text.trim(),
        if (_phoneCtrl.text.isNotEmpty) 'phone': _phoneCtrl.text.trim(),
        if (_addressCtrl.text.isNotEmpty) 'address': _addressCtrl.text.trim(),
      });
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Failed to save. Please try again.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: 'Add Supplier',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (widget.farms.length > 1) ...[
                const _FieldLabel('Farm'),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _farmId,
                  decoration: _inputDeco('Select farm'),
                  items: widget.farms
                      .map((f) => DropdownMenuItem<String>(
                            value: f['id']?.toString(),
                            child: Text(f['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _farmId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Supplier Name *'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _nameCtrl,
                decoration: _inputDeco('e.g. Rahman Feed Store'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Phone'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _phoneCtrl,
                decoration: _inputDeco('e.g. 01712345678'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Address'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _addressCtrl,
                decoration: _inputDeco('e.g. Dhaka, Bangladesh'),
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
                      : const Text('Save Supplier',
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

// ── Edit Schedule Sheet ───────────────────────────────────────────────────────

class _EditScheduleSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final List<Map<String, dynamic>> feedTypes;
  final Map<String, dynamic>? existing;
  final VoidCallback onSaved;

  const _EditScheduleSheet({
    required this.farms,
    required this.feedTypes,
    required this.onSaved,
    this.existing,
  });

  @override
  State<_EditScheduleSheet> createState() => _EditScheduleSheetState();
}

class _EditScheduleSheetState extends State<_EditScheduleSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _freqCtrl = TextEditingController(text: '2');
  final _notesCtrl = TextEditingController();

  String? _farmId;
  String? _feedTypeId;
  DateTime _scheduledDate = DateTime.now();
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) _farmId = widget.farms.first['id']?.toString();

    if (_isEdit) {
      final e = widget.existing!;
      _farmId = e['farm']?.toString();
      _feedTypeId = e['feed_type']?.toString();
      _amountCtrl.text = e['amount_kg']?.toString() ?? '';
      _freqCtrl.text = e['frequency_per_day']?.toString() ?? '2';
      _notesCtrl.text = e['notes']?.toString() ?? '';
      final dateStr = e['scheduled_date']?.toString() ?? '';
      if (dateStr.isNotEmpty) {
        try { _scheduledDate = DateTime.parse(dateStr); } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _freqCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _scheduledDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_farmId == null) { setState(() => _error = 'Please select a farm.'); return; }
    if (_feedTypeId == null) { setState(() => _error = 'Please select a feed type.'); return; }

    setState(() { _saving = true; _error = null; });
    try {
      final body = {
        'farm': _farmId,
        'feed_type': _feedTypeId,
        'amount_kg': double.parse(_amountCtrl.text.trim()),
        'frequency_per_day': int.tryParse(_freqCtrl.text.trim()) ?? 2,
        'scheduled_date': _fmtDate(_scheduledDate),
        if (_notesCtrl.text.isNotEmpty) 'notes': _notesCtrl.text.trim(),
      };

      if (_isEdit) {
        await ApiService.patch(
            '/feed/feed-schedules/${widget.existing!['id']}/', data: body);
      } else {
        await ApiService.post('/feed/feed-schedules/', data: body);
      }
      if (mounted) Navigator.pop(context);
      widget.onSaved();
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message']?.toString() ??
          'Failed to save. Please try again.';
      if (mounted) setState(() { _saving = false; _error = msg; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetContainer(
      title: _isEdit ? 'Edit Schedule' : 'Add Schedule',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (widget.farms.length > 1) ...[
                const _FieldLabel('Farm'),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _farmId,
                  decoration: _inputDeco('Select farm'),
                  items: widget.farms
                      .map((f) => DropdownMenuItem<String>(
                            value: f['id']?.toString(),
                            child: Text(f['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _farmId = v),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const _FieldLabel('Feed Type *'),
              DropdownButtonFormField<String>(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                value: _feedTypeId,
                decoration: _inputDeco('Select feed type'),
                items: widget.feedTypes
                    .map((t) => DropdownMenuItem<String>(
                          value: t['id']?.toString(),
                          child: Text(t['name']?.toString() ?? ''),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _feedTypeId = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Amount (kg) *'),
                        TextFormField(
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          controller: _amountCtrl,
                          decoration: _inputDeco('e.g. 200'),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            if (double.tryParse(v.trim()) == null) return 'Invalid';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Times/day'),
                        TextFormField(
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          controller: _freqCtrl,
                          decoration: _inputDeco('e.g. 2'),
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Schedule Date *'),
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
                      Text(_fmtDate(_scheduledDate),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _FieldLabel('Notes'),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _notesCtrl,
                decoration: _inputDeco('Optional notes'),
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
                      : Text(_isEdit ? 'Update Schedule' : 'Save Schedule',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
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
