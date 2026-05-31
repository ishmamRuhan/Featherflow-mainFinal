import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class PharmacyOrdersScreen extends StatefulWidget {
  const PharmacyOrdersScreen({super.key});

  @override
  State<PharmacyOrdersScreen> createState() => _PharmacyOrdersScreenState();
}

class _PharmacyOrdersScreenState extends State<PharmacyOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _loading = true;
  List<Map<String, dynamic>> _orders = [];
  final Set<int> _busy = {};

  static const _tabs = ['Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'];
  static const _nextStatus = {
    'Pending': 'Processing',
    'Processing': 'Shipped',
    'Shipped': 'Delivered',
  };

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is Map && data['results'] != null) return data['results'] as List;
    if (data is List) return data;
    return [];
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.get('/pharmacy/orders/');
      final raw = (res.data as Map?)?['data'] ?? res.data;
      setState(() {
        _orders = _extractList(raw).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _forTab(String status) =>
      _orders.where((o) => o['status'] == status).toList();

  Future<void> _updateStatus(int id, String newStatus) async {
    setState(() => _busy.add(id));
    try {
      await ApiService.patch('/pharmacy/orders/$id/status/', data: {'status': newStatus});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Order updated to $newStatus'),
          backgroundColor: AppColors.primary,
        ));
      }
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to update'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _cancelOrder(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order'),
        content: const Text('Are you sure you want to cancel this order?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) _updateStatus(id, 'Cancelled');
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Delivered': return AppColors.primary;
      case 'Shipped': return const Color(0xFF2196F3);
      case 'Processing': return Colors.purple;
      case 'Cancelled': return Colors.red;
      default: return Colors.orange;
    }
  }

  String _fmtAmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    return '৳${d.toStringAsFixed(0)}';
  }

  String _fmtDate(dynamic dt) {
    if (dt == null) return '';
    try {
      final p = DateTime.parse(dt.toString());
      return '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return dt.toString();
    }
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final id = order['id'] as int? ?? 0;
    final status = order['status']?.toString() ?? 'Pending';
    final isBusy = _busy.contains(id);
    final next = _nextStatus[status];
    final items = (order['items'] as List?) ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Order #$id',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(status,
                      style: TextStyle(color: _statusColor(status), fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (order['farmer_name'] != null || order['farmer'] != null)
              _InfoRow(Icons.person_outline, 'Customer: ${order['farmer_name'] ?? order['farmer']}'),
            if (order['total_amount'] != null)
              _InfoRow(Icons.monetization_on_outlined, 'Total: ${_fmtAmt(order['total_amount'])}'),
            if (order['delivery_address'] != null && order['delivery_address'].toString().isNotEmpty)
              _InfoRow(Icons.location_on_outlined, order['delivery_address'].toString()),
            _InfoRow(Icons.calendar_today_outlined, _fmtDate(order['created_at'])),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('${items.length} item${items.length > 1 ? 's' : ''}',
                  style: const TextStyle(fontSize: 12, color: Colors.black45)),
            ],
            if (next != null || status == 'Pending' || status == 'Processing') ...[
              const SizedBox(height: 12),
              Row(children: [
                if (status != 'Cancelled' && status != 'Delivered')
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isBusy ? null : () => _cancelOrder(id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Cancel', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                if (next != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isBusy ? null : () => _updateStatus(id, next),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: isBusy
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text('Mark $next', style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ]),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Orders',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.black45,
          indicatorColor: AppColors.primary,
          isScrollable: true,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: _tabs.map((status) {
                final items = _forTab(status);
                return items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 48, color: Colors.black26),
                            const SizedBox(height: 12),
                            Text('No $status orders', style: const TextStyle(color: Colors.black38, fontSize: 15)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          itemBuilder: (_, i) => _orderCard(items[i]),
                        ),
                      );
              }).toList(),
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 13, color: Colors.black38),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: Colors.black54))),
        ],
      ),
    );
  }
}
