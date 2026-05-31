import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DeliveryOrdersScreen extends StatefulWidget {
  const DeliveryOrdersScreen({super.key});

  @override
  State<DeliveryOrdersScreen> createState() => _DeliveryOrdersScreenState();
}

class _DeliveryOrdersScreenState extends State<DeliveryOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _loading = true;
  List<Map<String, dynamic>> _myOrders = [];
  List<Map<String, dynamic>> _available = [];
  final Set<int> _busy = {};

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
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
      final res = await ApiService.get('/delivery/orders/');
      final raw0 = (res.data as Map?)?['data'] ?? res.data;
      setState(() => _myOrders = _extractList(raw0).cast<Map<String, dynamic>>());
      try {
        final avRes = await ApiService.get('/delivery/orders/available/');
        final raw1 = (avRes.data as Map?)?['data'] ?? avRes.data;
        setState(() => _available = _extractList(raw1).cast<Map<String, dynamic>>());
      } catch (_) {}
      setState(() => _loading = false);
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _accept(int id) async {
    setState(() => _busy.add(id));
    try {
      await ApiService.post('/delivery/orders/$id/accept/', data: {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order accepted!'), backgroundColor: AppColors.primary),
        );
      }
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to accept'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  Future<void> _markDelivered(int id) async {
    setState(() => _busy.add(id));
    try {
      await ApiService.patch('/delivery/orders/$id/', data: {'status': 'Delivered'});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marked as delivered!'), backgroundColor: AppColors.primary),
        );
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

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'delivered': return AppColors.primary;
      case 'accepted':
      case 'in_transit': return const Color(0xFF2196F3);
      case 'cancelled': return Colors.red;
      default: return Colors.orange;
    }
  }

  String _fmtAmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    return '৳${d.toStringAsFixed(0)}';
  }

  Widget _orderCard(Map<String, dynamic> order, {bool isAvailable = false}) {
    final id = order['id'] as int? ?? 0;
    final status = order['status']?.toString() ?? 'Pending';
    final isBusy = _busy.contains(id);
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
                const Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Order #$id',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                if (!isAvailable)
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
            const SizedBox(height: 10),
            if (order['pickup_address'] != null)
              _InfoRow(Icons.radio_button_on, 'Pickup: ${order['pickup_address']}', color: Colors.green),
            if (order['delivery_address'] != null)
              _InfoRow(Icons.location_on_outlined, 'Deliver: ${order['delivery_address']}', color: Colors.red),
            if (order['delivery_fee'] != null || order['fee'] != null)
              _InfoRow(Icons.monetization_on_outlined, 'Fee: ${_fmtAmt(order['delivery_fee'] ?? order['fee'])}'),
            if (order['customer_name'] != null)
              _InfoRow(Icons.person_outline, order['customer_name'].toString()),
            const SizedBox(height: 12),
            if (isAvailable)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isBusy ? null : () => _accept(id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: isBusy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Accept Order'),
                ),
              )
            else if (status == 'Accepted' || status == 'In Transit' || status == 'in_transit')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isBusy ? null : () => _markDelivered(id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: isBusy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Mark Delivered'),
                ),
              ),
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
          unselectedLabelColor: Colors.black54,
          indicatorColor: AppColors.primary,
          tabs: const [Tab(text: 'My Orders'), Tab(text: 'Available')],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: [
                // My Orders
                _myOrders.isEmpty
                    ? _EmptyState(icon: Icons.inbox_outlined, message: 'No orders assigned')
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _myOrders.length,
                          itemBuilder: (_, i) => _orderCard(_myOrders[i]),
                        ),
                      ),
                // Available
                _available.isEmpty
                    ? _EmptyState(icon: Icons.search_outlined, message: 'No available orders')
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _available.length,
                          itemBuilder: (_, i) => _orderCard(_available[i], isAvailable: true),
                        ),
                      ),
              ],
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const _InfoRow(this.icon, this.text, {this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color ?? Colors.black45),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Colors.black54))),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.black26),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: Colors.black38, fontSize: 15)),
        ],
      ),
    );
  }
}
