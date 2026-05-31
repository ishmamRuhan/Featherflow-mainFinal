import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DeliveryAttendanceScreen extends StatefulWidget {
  const DeliveryAttendanceScreen({super.key});

  @override
  State<DeliveryAttendanceScreen> createState() =>
      _DeliveryAttendanceScreenState();
}

class _DeliveryAttendanceScreenState extends State<DeliveryAttendanceScreen> {
  bool _loading = true;
  bool _busy = false;
  List<Map<String, dynamic>> _history = [];
  Map<String, dynamic>? _todayRecord;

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

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String _nowTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.get('/delivery/attendance/');
      final raw = (res.data as Map?)?['data'] ?? res.data;
      final list = _extractList(raw).cast<Map<String, dynamic>>();
      final today = list.where((r) => r['date']?.toString().startsWith(_today) == true).firstOrNull;
      setState(() {
        _history = list;
        _todayRecord = today;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _checkIn() async {
    setState(() => _busy = true);
    try {
      await ApiService.post('/delivery/attendance/', data: {
        'date': _today,
        'check_in_time': _nowTime(),
        'status': 'Present',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checked in successfully!'), backgroundColor: AppColors.primary),
        );
      }
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to check in'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkOut() async {
    final id = _todayRecord?['id'];
    if (id == null) return;
    setState(() => _busy = true);
    try {
      await ApiService.patch('/delivery/attendance/$id/', data: {
        'check_out_time': _nowTime(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checked out successfully!'), backgroundColor: AppColors.primary),
        );
      }
      await _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to check out'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
    final hasCheckedIn = _todayRecord != null;
    final hasCheckedOut = _todayRecord?['check_out_time'] != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Attendance',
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
                  // Today card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_today,
                            style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 4),
                        const Text("Today's Attendance",
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 16),
                        Row(children: [
                          _TimeChip(
                            label: 'Check In',
                            time: _todayRecord?['check_in_time']?.toString() ?? '--:--',
                            icon: Icons.login_outlined,
                          ),
                          const SizedBox(width: 12),
                          _TimeChip(
                            label: 'Check Out',
                            time: _todayRecord?['check_out_time']?.toString() ?? '--:--',
                            icon: Icons.logout_outlined,
                          ),
                        ]),
                        const SizedBox(height: 16),
                        if (!hasCheckedIn)
                          _AttendanceButton(
                            label: 'Check In',
                            icon: Icons.login_outlined,
                            onPressed: _busy ? null : _checkIn,
                            busy: _busy,
                          )
                        else if (!hasCheckedOut)
                          _AttendanceButton(
                            label: 'Check Out',
                            icon: Icons.logout_outlined,
                            onPressed: _busy ? null : _checkOut,
                            busy: _busy,
                            isCheckOut: true,
                          )
                        else
                          Row(children: [
                            const Icon(Icons.check_circle, color: Colors.white, size: 18),
                            const SizedBox(width: 6),
                            const Text('Attendance complete for today',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Attendance History',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
                  const SizedBox(height: 12),
                  if (_history.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text('No attendance records', style: TextStyle(color: Colors.black38)),
                      ),
                    )
                  else
                    ..._history.map((r) {
                      final isPresent = (r['status'] ?? '').toString().toLowerCase() == 'present';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            radius: 18,
                            backgroundColor: isPresent
                                ? AppColors.primary.withOpacity(0.1)
                                : Colors.red.withOpacity(0.1),
                            child: Icon(
                              isPresent ? Icons.check_outlined : Icons.close_outlined,
                              size: 18,
                              color: isPresent ? AppColors.primary : Colors.red,
                            ),
                          ),
                          title: Text(_fmtDate(r['date']),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text(
                            'In: ${r['check_in_time'] ?? '--'}  |  Out: ${r['check_out_time'] ?? '--'}',
                            style: const TextStyle(fontSize: 12, color: Colors.black45),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isPresent
                                  ? AppColors.primary.withOpacity(0.1)
                                  : Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              r['status']?.toString() ?? '',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isPresent ? AppColors.primary : Colors.red,
                              ),
                            ),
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

class _TimeChip extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  const _TimeChip({required this.label, required this.time, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
                Text(time, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;
  final bool isCheckOut;

  const _AttendanceButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.busy,
    this.isCheckOut = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
            : Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: isCheckOut ? Colors.red : AppColors.primary,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
