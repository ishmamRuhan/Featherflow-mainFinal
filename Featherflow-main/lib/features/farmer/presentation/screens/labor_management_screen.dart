import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class LaborManagementScreen extends StatefulWidget {
  const LaborManagementScreen({super.key});

  @override
  State<LaborManagementScreen> createState() => _LaborManagementScreenState();
}

class _LaborManagementScreenState extends State<LaborManagementScreen> {
  bool _isLoading = true;

  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _attendance = [];
  List<Map<String, dynamic>> _payrolls = [];
  List<Map<String, dynamic>> _workers = [];
  List<Map<String, dynamic>> _farms = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiService.get('/labor/workers/summary/'),
        ApiService.get('/labor/attendance/today/'),
        ApiService.get('/labor/payrolls/'),
        ApiService.get('/labor/workers/'),
        ApiService.get('/farm/farms/'),
      ]);

      final summary =
          ((results[0].data as Map?)?['data'] as Map<String, dynamic>?) ?? {};
      final attendance = _extractList(results[1]);
      final payrolls = _extractList(results[2]);
      final workers = _extractList(results[3]);
      final farms = _extractList(results[4]);

      if (mounted) {
        setState(() {
          _summary = summary;
          _attendance = attendance;
          _payrolls = payrolls;
          _workers = workers;
          _farms = farms;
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

  // ── Add Worker ────────────────────────────────────────────────────────────────

  Future<void> _showAddWorkerSheet() async {
    if (_farms.isEmpty) {
      _snack('Create a farm first before adding workers.');
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddWorkerSheet(
        farms: _farms,
        onSaved: _loadData,
      ),
    );
  }

  // ── Mark Attendance ───────────────────────────────────────────────────────────

  Future<void> _showMarkAttendanceSheet() async {
    if (_workers.isEmpty) {
      _snack('No workers to mark attendance for.');
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _MarkAttendanceSheet(
        workers: _workers,
        existingAttendance: _attendance,
        onSaved: _loadData,
      ),
    );
  }

  // ── Pay individual payroll ────────────────────────────────────────────────────

  Future<void> _payWorker(Map<String, dynamic> payroll) async {
    if (payroll['status'] == 'Paid') {
      _snack('Already paid.');
      return;
    }
    final confirmed = await _confirm(
      'Pay ${payroll['worker_name']}?',
      'Mark ${_fmtAmt(_toDouble(payroll['total_amount']))} as paid for ${payroll['month']}?',
    );
    if (!confirmed) return;
    try {
      await ApiService.patch('/labor/payrolls/${payroll['id']}/',
          data: {'status': 'Paid'});
      _snack('Payment recorded.');
      _loadData();
    } on DioException catch (e) {
      _snack(ApiService.errorMessage(e));
    }
  }

  // ── Pay All ───────────────────────────────────────────────────────────────────

  Future<void> _payAllWorkers() async {
    final pending =
        _payrolls.where((p) => p['status'] == 'Pending').toList();
    if (pending.isEmpty) {
      _snack('No pending payroll records.');
      return;
    }
    final total = pending.fold<double>(
        0, (sum, p) => sum + _toDouble(p['total_amount']));
    final confirmed = await _confirm(
      'Pay All Workers',
      'Mark ${pending.length} payroll records (${_fmtAmt(total)} total) as Paid?',
    );
    if (!confirmed) return;

    int succeeded = 0;
    for (final p in pending) {
      try {
        await ApiService.patch('/labor/payrolls/${p['id']}/',
            data: {'status': 'Paid'});
        succeeded++;
      } on DioException {
        // continue with others
      }
    }
    _snack('$succeeded of ${pending.length} payments recorded.');
    _loadData();
  }

  // ── Delete Worker ─────────────────────────────────────────────────────────────

  Future<void> _deleteWorker(Map<String, dynamic> worker) async {
    final confirmed = await _confirm(
      'Remove ${worker['name']}?',
      'This will remove the worker record. Attendance and payroll history will be kept.',
    );
    if (!confirmed) return;
    try {
      await ApiService.delete('/labor/workers/${worker['id']}/');
      _snack('Worker removed.');
      _loadData();
    } on DioException catch (e) {
      _snack(ApiService.errorMessage(e));
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _confirm(String title, String body) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title,
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w700)),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        false;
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
          'Labor Management',
          style: TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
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
                    _SummarySection(summary: _summary),
                    _AttendanceSection(
                      attendance: _attendance,
                      onMarkAttendance: _showMarkAttendanceSheet,
                    ),
                    _PayrollSection(
                      payrolls: _payrolls,
                      onPayWorker: _payWorker,
                      onPayAll: _payAllWorkers,
                    ),
                    _WorkerListSection(
                      workers: _workers,
                      onAddWorker: _showAddWorkerSheet,
                      onDeleteWorker: _deleteWorker,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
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

// ── Summary Section ───────────────────────────────────────────────────────────

class _SummarySection extends StatelessWidget {
  final Map<String, dynamic> summary;
  const _SummarySection({required this.summary});

  @override
  Widget build(BuildContext context) {
    final totalWorkers = summary['totalWorkers']?.toString() ?? '0';
    final presentToday = summary['presentToday']?.toString() ?? '0';
    final absentCount = summary['absentCount']?.toString() ?? '0';
    final monthlyPayroll = _toDouble(summary['monthlyPayroll']);

    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Workforce Overview',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: AppSpacing.md),
          Row(children: [
            Expanded(
                child: _SummaryCard(
                    label: 'Total Workers',
                    value: totalWorkers,
                    icon: Icons.people_outline)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: _SummaryCard(
                    label: 'Present Today',
                    value: presentToday,
                    icon: Icons.check_circle_outline,
                    valueColor: AppColors.secondary)),
          ]),
          const SizedBox(height: AppSpacing.sm),
          Row(children: [
            Expanded(
                child: _SummaryCard(
                    label: 'Absent',
                    value: absentCount,
                    icon: Icons.cancel_outlined,
                    valueColor: AppColors.error)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: _SummaryCard(
                    label: 'Monthly Payroll',
                    value: _fmtAmt(monthlyPayroll),
                    icon: Icons.account_balance_wallet_outlined)),
          ]),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color valueColor;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor = Colors.white,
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
      child: Row(children: [
        Icon(icon, color: Colors.white54, size: 20),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    color: valueColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }
}

// ── Attendance Section ────────────────────────────────────────────────────────

enum _AttendanceStatus { present, absent, late }

class _AttendanceSection extends StatelessWidget {
  final List<Map<String, dynamic>> attendance;
  final VoidCallback onMarkAttendance;

  const _AttendanceSection(
      {required this.attendance, required this.onMarkAttendance});

  _AttendanceStatus _parseStatus(String s) {
    switch (s.toLowerCase()) {
      case 'present':
        return _AttendanceStatus.present;
      case 'late':
        return _AttendanceStatus.late;
      default:
        return _AttendanceStatus.absent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dateLabel =
        '${_dayName(today.weekday)}, ${today.day.toString().padLeft(2, '0')} ${_monthName(today.month)}';

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Attendance',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: AppRadius.smAll,
            ),
            child: Text(dateLabel,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary)),
          ),
        ]),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onMarkAttendance,
            icon: const Icon(Icons.how_to_reg_outlined, size: 16),
            label: const Text('Mark Attendance'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.secondary,
              side: const BorderSide(color: AppColors.secondary),
              padding:
                  const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              shape:
                  const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
              textStyle:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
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
                  offset: const Offset(0, 2))
            ],
          ),
          child: attendance.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No attendance records today',
                      style: TextStyle(color: Colors.black54)))
              : Column(children: [
                  const _AttendanceHeader(),
                  const Divider(height: 1, color: Color(0xFFDEEAE5)),
                  ...List.generate(attendance.length, (i) {
                    final a = attendance[i];
                    return Column(children: [
                      _AttendanceRow(
                        name: a['worker_name']?.toString() ?? '--',
                        role: a['worker_role']?.toString() ?? '--',
                        checkIn: a['check_in_time']?.toString() ?? '—',
                        status: _parseStatus(
                            a['status']?.toString() ?? 'Absent'),
                      ),
                      if (i < attendance.length - 1)
                        const Divider(
                            height: 1, color: Color(0xFFDEEAE5)),
                    ]);
                  }),
                ]),
        ),
      ]),
    );
  }

  String _dayName(int d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[(d - 1) % 7];
  }

  String _monthName(int m) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return months[m - 1];
  }
}

class _AttendanceHeader extends StatelessWidget {
  const _AttendanceHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        color: Color(0xFFF0F7F4),
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: const Row(children: [
        Expanded(flex: 3, child: _HeaderCell('Name')),
        Expanded(flex: 2, child: _HeaderCell('Role')),
        Expanded(flex: 2, child: _HeaderCell('Check-In')),
        Expanded(flex: 2, child: _HeaderCell('Status')),
      ]),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.primary));
  }
}

class _AttendanceRow extends StatelessWidget {
  final String name;
  final String role;
  final String checkIn;
  final _AttendanceStatus status;

  const _AttendanceRow(
      {required this.name,
      required this.role,
      required this.checkIn,
      required this.status});

  Color get _statusColor {
    switch (status) {
      case _AttendanceStatus.present:
        return AppColors.secondary;
      case _AttendanceStatus.absent:
        return AppColors.error;
      case _AttendanceStatus.late:
        return Colors.orange;
    }
  }

  String get _statusLabel {
    switch (status) {
      case _AttendanceStatus.present:
        return 'Present';
      case _AttendanceStatus.absent:
        return 'Absent';
      case _AttendanceStatus.late:
        return 'Late';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(children: [
        Expanded(
            flex: 3,
            child: Text(name,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87))),
        Expanded(
            flex: 2,
            child: Text(role,
                style:
                    const TextStyle(fontSize: 11, color: Colors.black54))),
        Expanded(
            flex: 2,
            child: Text(checkIn,
                style:
                    const TextStyle(fontSize: 11, color: Colors.black54))),
        Expanded(
          flex: 2,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.12),
              borderRadius: AppRadius.smAll,
            ),
            child: Text(_statusLabel,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _statusColor)),
          ),
        ),
      ]),
    );
  }
}

// ── Payroll Section ───────────────────────────────────────────────────────────

class _PayrollSection extends StatelessWidget {
  final List<Map<String, dynamic>> payrolls;
  final Future<void> Function(Map<String, dynamic>) onPayWorker;
  final VoidCallback onPayAll;

  const _PayrollSection({
    required this.payrolls,
    required this.onPayWorker,
    required this.onPayAll,
  });

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        payrolls.where((p) => p['status'] == 'Pending').length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Divider(color: Color(0xFFDEEAE5)),
        const SizedBox(height: AppSpacing.xs),
        Row(children: [
          const Text('Payroll',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87)),
          if (pendingCount > 0) ...[
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.15),
                borderRadius: AppRadius.smAll,
              ),
              child: Text('$pendingCount pending',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange)),
            ),
          ],
        ]),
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
                  offset: const Offset(0, 2))
            ],
          ),
          child: payrolls.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No payroll records',
                      style: TextStyle(color: Colors.black54)))
              : Column(children: [
                  const _PayrollHeader(),
                  const Divider(height: 1, color: Color(0xFFDEEAE5)),
                  ...List.generate(payrolls.length, (i) {
                    final p = payrolls[i];
                    return Column(children: [
                      _PayrollRow(
                          payroll: p, onPay: () => onPayWorker(p)),
                      if (i < payrolls.length - 1)
                        const Divider(
                            height: 1, color: Color(0xFFDEEAE5)),
                    ]);
                  }),
                ]),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onPayAll,
            icon: const Icon(Icons.payments_outlined, size: 18),
            label: Text(pendingCount > 0
                ? 'Pay All ($pendingCount pending)'
                : 'Pay All Workers'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  AppColors.primary.withValues(alpha: 0.4),
              disabledForegroundColor: Colors.white70,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.mdAll),
              textStyle: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ]),
    );
  }
}

class _PayrollHeader extends StatelessWidget {
  const _PayrollHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        color: Color(0xFFF0F7F4),
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: const Row(children: [
        Expanded(flex: 3, child: _HeaderCell('Worker')),
        Expanded(flex: 2, child: _HeaderCell('Month')),
        Expanded(flex: 1, child: _HeaderCell('Days')),
        Expanded(flex: 2, child: _HeaderCell('Amount')),
        Expanded(flex: 2, child: _HeaderCell('Action')),
      ]),
    );
  }
}

class _PayrollRow extends StatelessWidget {
  final Map<String, dynamic> payroll;
  final VoidCallback onPay;

  const _PayrollRow({required this.payroll, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final name = payroll['worker_name']?.toString() ?? '--';
    final month = payroll['month']?.toString() ?? '--';
    final daysWorked = (payroll['days_worked'] as num?)?.toInt() ?? 0;
    final totalAmount = _toDouble(payroll['total_amount']);
    final isPaid = payroll['status'] == 'Paid';

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(children: [
        Expanded(
            flex: 3,
            child: Text(name,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87))),
        Expanded(
            flex: 2,
            child: Text(month,
                style:
                    const TextStyle(fontSize: 11, color: Colors.black54))),
        Expanded(
            flex: 1,
            child: Text('${daysWorked}d',
                style:
                    const TextStyle(fontSize: 11, color: Colors.black54))),
        Expanded(
            flex: 2,
            child: Text(_fmtAmt(totalAmount),
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary))),
        Expanded(
          flex: 2,
          child: isPaid
              ? Container(
                  height: 28,
                  alignment: Alignment.center,
                  child: const Text('Paid',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary)),
                )
              : SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    onPressed: onPay,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.smAll),
                      textStyle: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('Pay'),
                  ),
                ),
        ),
      ]),
    );
  }
}

// ── Worker List Section ───────────────────────────────────────────────────────

class _WorkerListSection extends StatelessWidget {
  final List<Map<String, dynamic>> workers;
  final VoidCallback onAddWorker;
  final Future<void> Function(Map<String, dynamic>) onDeleteWorker;

  const _WorkerListSection({
    required this.workers,
    required this.onAddWorker,
    required this.onDeleteWorker,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Divider(color: Color(0xFFDEEAE5)),
        const SizedBox(height: AppSpacing.xs),
        Row(children: [
          const Text('Workers',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87)),
          const Spacer(),
          TextButton.icon(
            onPressed: onAddWorker,
            icon: const Icon(Icons.person_add_outlined, size: 16),
            label: const Text('Add Worker'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.secondary,
              textStyle: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
        const SizedBox(height: AppSpacing.sm),
        if (workers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(
              child: Column(children: [
                const Icon(Icons.people_outline,
                    size: 48, color: Colors.black26),
                const SizedBox(height: AppSpacing.sm),
                const Text('No workers yet',
                    style: TextStyle(color: Colors.black45)),
                const SizedBox(height: AppSpacing.sm),
                ElevatedButton.icon(
                  onPressed: onAddWorker,
                  icon: const Icon(Icons.person_add_outlined, size: 16),
                  label: const Text('Add First Worker'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.mdAll),
                  ),
                ),
              ]),
            ),
          )
        else
          ...workers.map((w) => _WorkerCard(
                worker: w,
                onDelete: () => onDeleteWorker(w),
              )),
      ]),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  final Map<String, dynamic> worker;
  final Future<void> Function() onDelete;

  const _WorkerCard({required this.worker, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final name = worker['name']?.toString() ?? '--';
    final role = worker['role']?.toString() ?? '--';
    final salary = _toDouble(worker['monthly_salary']);
    final status = worker['status']?.toString() ?? 'active';
    final phone = worker['phone']?.toString() ?? '';

    return Dismissible(
      key: Key(worker['id'].toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: AppRadius.lgAll,
        ),
        child: const Icon(Icons.delete_outline,
            color: Colors.white, size: 24),
      ),
      confirmDismiss: (_) async {
        await onDelete();
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: const Color(0xFFDEEAE5)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'W',
              style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87)),
                  const SizedBox(height: 2),
                  Text(role.replaceAll('_', ' '),
                      style: const TextStyle(
                          fontSize: 11, color: Colors.black54)),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(phone,
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black45)),
                  ],
                ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: status == 'active'
                    ? AppColors.secondary.withValues(alpha: 0.12)
                    : Colors.grey.withValues(alpha: 0.12),
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                status == 'active' ? 'Active' : 'Inactive',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: status == 'active'
                        ? AppColors.secondary
                        : Colors.grey),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              salary > 0 ? _fmtAmt(salary) : '--',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ── Add Worker Bottom Sheet ───────────────────────────────────────────────────

class _AddWorkerSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final VoidCallback onSaved;

  const _AddWorkerSheet({required this.farms, required this.onSaved});

  @override
  State<_AddWorkerSheet> createState() => _AddWorkerSheetState();
}

class _AddWorkerSheetState extends State<_AddWorkerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _salaryCtrl = TextEditingController();
  final _dailyWageCtrl = TextEditingController();

  String _selectedRole = 'shed_supervisor';
  String? _selectedFarmId;
  DateTime _hireDate = DateTime.now();
  bool _submitting = false;
  String? _error;

  static const _roles = [
    ('shed_supervisor', 'Shed Supervisor'),
    ('feed_operator', 'Feed Operator'),
    ('egg_collector', 'Egg Collector'),
    ('cleaner', 'Cleaner'),
    ('medicine_handler', 'Medicine Handler'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) {
      _selectedFarmId = widget.farms.first['id'].toString();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _salaryCtrl.dispose();
    _dailyWageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _hireDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _hireDate = picked);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ApiService.post('/labor/workers/', data: {
        'farm': _selectedFarmId,
        'name': _nameCtrl.text.trim(),
        'role': _selectedRole,
        'phone': _phoneCtrl.text.trim(),
        'hire_date':
            '${_hireDate.year}-${_hireDate.month.toString().padLeft(2, '0')}-${_hireDate.day.toString().padLeft(2, '0')}',
        if (_salaryCtrl.text.trim().isNotEmpty)
          'monthly_salary': double.tryParse(_salaryCtrl.text.trim()),
        if (_dailyWageCtrl.text.trim().isNotEmpty)
          'daily_wage': double.tryParse(_dailyWageCtrl.text.trim()),
      });
      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
      }
    } on DioException catch (e) {
      setState(() {
        _submitting = false;
        _error = ApiService.errorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md + bottomPad),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  const Text('Add Worker',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary)),
                  const Spacer(),
                  IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context)),
                ]),
                const SizedBox(height: AppSpacing.md),

                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Text(_error!,
                        style: const TextStyle(color: AppColors.error)),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],

                // Farm selector
                if (widget.farms.length > 1) ...[
                  const Text('Farm',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                  const SizedBox(height: AppSpacing.xs),
                  DropdownButtonFormField<String>(
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                    value: _selectedFarmId,
                    decoration: _inputDecoration('Select farm'),
                    items: widget.farms
                        .map((f) => DropdownMenuItem(
                              value: f['id'].toString(),
                              child: Text(f['name']?.toString() ?? ''),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedFarmId = v),
                    validator: (v) =>
                        v == null ? 'Select a farm' : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Name
                const Text('Full Name *',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                const SizedBox(height: AppSpacing.xs),
                TextFormField(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  controller: _nameCtrl,
                  decoration: _inputDecoration('e.g. Karim Hossain'),
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: AppSpacing.md),

                // Role
                const Text('Role *',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<String>(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  value: _selectedRole,
                  decoration: _inputDecoration('Select role'),
                  items: _roles
                      .map((r) => DropdownMenuItem(
                            value: r.$1,
                            child: Text(r.$2),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _selectedRole = v ?? _selectedRole),
                ),
                const SizedBox(height: AppSpacing.md),

                // Phone
                const Text('Phone',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                const SizedBox(height: AppSpacing.xs),
                TextFormField(
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  controller: _phoneCtrl,
                  decoration: _inputDecoration('01XXXXXXXXX'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.md),

                // Hire Date
                const Text('Hire Date *',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                const SizedBox(height: AppSpacing.xs),
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 16, color: Colors.black54),
                      const SizedBox(width: 8),
                      Text(
                        '${_hireDate.year}-${_hireDate.month.toString().padLeft(2, '0')}-${_hireDate.day.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                            fontSize: 14, color: Colors.black87),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Salary
                Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Monthly Salary (৳)',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87)),
                          const SizedBox(height: AppSpacing.xs),
                          TextFormField(
                            style: const TextStyle(color: Colors.black87, fontSize: 14),
                            controller: _salaryCtrl,
                            decoration: _inputDecoration('0.00'),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                          ),
                        ]),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Daily Wage (৳)',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87)),
                          const SizedBox(height: AppSpacing.xs),
                          TextFormField(
                            style: const TextStyle(color: Colors.black87, fontSize: 14),
                            controller: _dailyWageCtrl,
                            decoration: _inputDecoration('0.00'),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                          ),
                        ]),
                  ),
                ]),
                const SizedBox(height: AppSpacing.lg),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md),
                      shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.mdAll),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Add Worker',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFF7F9F8),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: AppColors.secondary, width: 1.5)),
    );
  }
}

// ── Mark Attendance Bottom Sheet ──────────────────────────────────────────────

class _MarkAttendanceSheet extends StatefulWidget {
  final List<Map<String, dynamic>> workers;
  final List<Map<String, dynamic>> existingAttendance;
  final VoidCallback onSaved;

  const _MarkAttendanceSheet({
    required this.workers,
    required this.existingAttendance,
    required this.onSaved,
  });

  @override
  State<_MarkAttendanceSheet> createState() => _MarkAttendanceSheetState();
}

class _MarkAttendanceSheetState extends State<_MarkAttendanceSheet> {
  final Map<String, String> _statuses = {};
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final existingMap = {
      for (final a in widget.existingAttendance)
        a['worker'].toString(): a['status']?.toString() ?? 'Present'
    };
    for (final w in widget.workers) {
      final id = w['id'].toString();
      _statuses[id] = existingMap[id] ?? 'Present';
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final today =
        '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';

    final existingWorkerIds = {
      for (final a in widget.existingAttendance)
        a['worker'].toString(): a['id'].toString()
    };

    int saved = 0;
    for (final w in widget.workers) {
      final workerId = w['id'].toString();
      final status = _statuses[workerId] ?? 'Present';
      try {
        if (existingWorkerIds.containsKey(workerId)) {
          await ApiService.patch(
              '/labor/attendance/${existingWorkerIds[workerId]}/',
              data: {'status': status});
        } else {
          await ApiService.post('/labor/attendance/', data: {
            'worker': int.tryParse(workerId) ?? workerId,
            'date': today,
            'status': status,
          });
        }
        saved++;
      } on DioException {
        // skip
      }
    }

    if (mounted) {
      Navigator.pop(context);
      widget.onSaved();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md + bottomPad),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Text('Mark Attendance',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary)),
          const Spacer(),
          IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context)),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Today: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
          style:
              const TextStyle(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: AppSpacing.md),
        ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.4),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: widget.workers.length,
            itemBuilder: (_, i) {
              final w = widget.workers[i];
              final id = w['id'].toString();
              return Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor:
                        AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      (w['name']?.toString() ?? 'W')[0].toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(w['name']?.toString() ?? '--',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87)),
                  ),
                  _StatusChip(
                    value: _statuses[id] ?? 'Present',
                    onChanged: (v) => setState(() => _statuses[id] = v),
                  ),
                ]),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _submitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(vertical: AppSpacing.md),
              shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.mdAll),
            ),
            child: _submitting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Save Attendance',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String value;
  final void Function(String) onChanged;

  const _StatusChip({required this.value, required this.onChanged});

  static const _options = ['Present', 'Late', 'Absent'];

  Color _color(String s) {
    switch (s) {
      case 'Present':
        return AppColors.secondary;
      case 'Late':
        return Colors.orange;
      default:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: _options.map((opt) {
        final isSelected = value == opt;
        final c = _color(opt);
        return GestureDetector(
          onTap: () => onChanged(opt),
          child: Container(
            margin: const EdgeInsets.only(left: 4),
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isSelected ? c : c.withValues(alpha: 0.08),
              borderRadius: AppRadius.smAll,
              border: Border.all(
                  color: isSelected ? c : c.withValues(alpha: 0.3)),
            ),
            child: Text(
              opt,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : c),
            ),
          ),
        );
      }).toList(),
    );
  }
}
