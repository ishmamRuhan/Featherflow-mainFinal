import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DeliveryEarningsScreen extends StatefulWidget {
  const DeliveryEarningsScreen({super.key});

  @override
  State<DeliveryEarningsScreen> createState() => _DeliveryEarningsScreenState();
}

class _DeliveryEarningsScreenState extends State<DeliveryEarningsScreen> {
  bool _loading = true;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _earnings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is Map && data['results'] != null) return data['results'] as List;
    if (data is List) return data;
    return [];
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      try {
        final sumRes = await ApiService.get('/delivery/earnings/summary/');
        final raw0 = (sumRes.data as Map?)?['data'] ?? sumRes.data;
        _summary = (raw0 as Map?)?.cast<String, dynamic>() ?? {};
      } catch (_) {}
      final res = await ApiService.get('/delivery/earnings/');
      final raw1 = (res.data as Map?)?['data'] ?? res.data;
      setState(() {
        _earnings = _extractList(raw1).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String _fmtAmt(dynamic v) {
    final d = double.tryParse(v?.toString() ?? '0') ?? 0;
    if (d >= 1000) return '৳${(d / 1000).toStringAsFixed(1)}K';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Earnings',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(children: [
                    _SummaryCard(
                      label: 'Total Earned',
                      value: _fmtAmt(_summary['total_earnings'] ?? _summary['total'] ?? 0),
                      icon: Icons.account_balance_wallet_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    _SummaryCard(
                      label: 'Pending',
                      value: _fmtAmt(_summary['pending_amount'] ?? _summary['pending'] ?? 0),
                      icon: Icons.hourglass_empty_outlined,
                      color: Colors.orange,
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    _SummaryCard(
                      label: 'Completed',
                      value: _fmtAmt(_summary['completed_amount'] ?? _summary['paid'] ?? 0),
                      icon: Icons.check_circle_outline,
                      color: const Color(0xFF2196F3),
                    ),
                    const SizedBox(width: 12),
                    _SummaryCard(
                      label: 'Deliveries',
                      value: (_summary['total_deliveries'] ?? _earnings.length).toString(),
                      icon: Icons.local_shipping_outlined,
                      color: Colors.purple,
                    ),
                  ]),
                  const SizedBox(height: 20),
                  const Text('Earnings History',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
                  const SizedBox(height: 12),
                  if (_earnings.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text('No earnings records', style: TextStyle(color: Colors.black38, fontSize: 15)),
                      ),
                    )
                  else
                    ..._earnings.map((e) {
                      final isPaid = (e['payment_status'] ?? e['status'] ?? '').toString().toLowerCase() == 'paid';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            child: const Icon(Icons.local_shipping_outlined, color: AppColors.primary, size: 20),
                          ),
                          title: Text(
                            e['order_id'] != null ? 'Order #${e['order_id']}' : (e['description']?.toString() ?? 'Delivery fee'),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          subtitle: Text(_fmtDate(e['created_at'] ?? e['date']),
                              style: const TextStyle(fontSize: 12, color: Colors.black45)),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(_fmtAmt(e['amount'] ?? e['fee'] ?? 0),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.primary)),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isPaid
                                      ? AppColors.primary.withOpacity(0.1)
                                      : Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  isPaid ? 'Paid' : 'Pending',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isPaid ? AppColors.primary : Colors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.black45)),
          ],
        ),
      ),
    );
  }
}
