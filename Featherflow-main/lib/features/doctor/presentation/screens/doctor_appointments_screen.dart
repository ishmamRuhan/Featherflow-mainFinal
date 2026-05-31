import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({super.key});

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _loading = true;
  List<Map<String, dynamic>> _all = [];

  static const _tabs = ['Scheduled', 'Confirmed', 'Completed', 'Cancelled'];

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
      final res = await ApiService.get('/consultation/appointments/');
      final raw = (res.data as Map?)?['data'] ?? res.data;
      final list = _extractList(raw);
      setState(() {
        _all = list.cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _filtered(String status) =>
      _all.where((a) => (a['status'] ?? '') == status).toList();

  Future<void> _updateStatus(int id, String status) async {
    try {
      await ApiService.patch('/consultation/appointments/$id/', data: {'status': status});
      _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Appointment $status'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to update'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  Future<void> _confirmCancel(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Appointment'),
        content: const Text('Are you sure you want to cancel this appointment?'),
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

  String _fmtDate(dynamic dt) {
    if (dt == null) return '';
    try {
      final p = DateTime.parse(dt.toString());
      return '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return dt.toString();
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Confirmed': return const Color(0xFF2196F3);
      case 'Completed': return AppColors.primary;
      case 'Cancelled': return Colors.red;
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Appointments',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.black54,
          indicatorColor: AppColors.primary,
          isScrollable: true,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: _tabs.map((t) => _AppointmentList(
                items: _filtered(t),
                onConfirm: (id) => _updateStatus(id, 'Confirmed'),
                onComplete: (id) => _updateStatus(id, 'Completed'),
                onCancel: (id) => _confirmCancel(id),
                fmtDate: _fmtDate,
                statusColor: _statusColor,
              )).toList(),
            ),
    );
  }
}

class _AppointmentList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final void Function(int) onConfirm;
  final void Function(int) onComplete;
  final void Function(int) onCancel;
  final String Function(dynamic) fmtDate;
  final Color Function(String) statusColor;

  const _AppointmentList({
    required this.items,
    required this.onConfirm,
    required this.onComplete,
    required this.onCancel,
    required this.fmtDate,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_outlined, size: 48, color: Colors.black26),
            SizedBox(height: 12),
            Text('No appointments', style: TextStyle(color: Colors.black38, fontSize: 15)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final a = items[i];
          final id = a['id'] as int? ?? 0;
          final status = a['status']?.toString() ?? '';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          a['farmer_name']?.toString() ?? a['farmer']?.toString() ?? 'Farmer',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(status,
                            style: TextStyle(color: statusColor(status), fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _Row(Icons.calendar_today_outlined, fmtDate(a['scheduled_date'] ?? a['date'])),
                  if (a['time_slot'] != null) _Row(Icons.access_time_outlined, a['time_slot'].toString()),
                  if (a['consultation_type'] != null) _Row(Icons.medical_services_outlined, a['consultation_type'].toString()),
                  if (a['fee'] != null) _Row(Icons.monetization_on_outlined, '৳${a['fee']}'),
                  const SizedBox(height: 12),
                  if (status == 'Scheduled')
                    Row(children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => onCancel(id),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => onConfirm(id),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2196F3), foregroundColor: Colors.white),
                          child: const Text('Confirm'),
                        ),
                      ),
                    ]),
                  if (status == 'Confirmed')
                    Row(children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => onCancel(id),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => onComplete(id),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                          child: const Text('Complete'),
                        ),
                      ),
                    ]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Row(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.black45),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: Colors.black54))),
        ],
      ),
    );
  }
}
