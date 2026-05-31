import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/theme/theme.dart';
import 'package:featherflow/core/services/api_service.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  bool _isLoading = true;
  String _userName = '';
  List<Map<String, dynamic>> _appointments = [];
  double _totalEarnings = 0;
  double _pendingAmount = 0;
  int _pendingCount = 0;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is Map && data.containsKey('results')) {
      return data['results'] as List<dynamic>;
    }
    if (data is List) return data;
    return [];
  }

  String _fmtAmt(double v) {
    if (v >= 1000000) return '৳${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '৳${(v / 1000).toStringAsFixed(1)}K';
    return '৳${v.toStringAsFixed(0)}';
  }

  String _fmtDate(dynamic dt) {
    if (dt == null) return '';
    try {
      final parsed = DateTime.parse(dt.toString());
      return '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return dt.toString();
    }
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.get('/auth/users/me/'),
        ApiService.get('/consultation/appointments/?role=doctor'),
        ApiService.get('/consultation/earnings/summary/'),
      ]);

      final userRes = results[0];
      final apptRes = results[1];
      final earningsRes = results[2];

      String userName = '';
      List<Map<String, dynamic>> appointments = [];
      double totalEarnings = 0;
      double pendingAmount = 0;

      try {
        final userData = userRes.data['data'];
        userName = userData['first_name'] ?? '';
      } on DioException catch (_) {}

      try {
        final raw = apptRes.data;
        final list = _extractList(raw);
        appointments = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } on DioException catch (_) {}

      try {
        final earningsData = earningsRes.data['data'];
        totalEarnings = (earningsData['totalEarnings'] ?? 0).toDouble();
        pendingAmount = (earningsData['pendingAmount'] ?? 0).toDouble();
      } on DioException catch (_) {}

      final pendingCount = appointments.where((a) {
        final s = (a['status'] ?? '').toString().toLowerCase();
        return s == 'pending' || s == 'scheduled';
      }).length;

      if (mounted) {
        setState(() {
          _userName = userName;
          _appointments = appointments;
          _totalEarnings = totalEarnings;
          _pendingAmount = pendingAmount;
          _pendingCount = pendingCount;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onNavTap(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    const routes = [
      null,
      '/doctor/appointments',
      '/doctor/case-notes',
      '/doctor/prescriptions',
      '/doctor/earnings',
    ];
    final route = routes[index];
    if (route != null) context.go(route);
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'scheduled':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        automaticallyImplyLeading: false,
        title: const Text(
          'Featherflow',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.secondary,
              child: Text(
                _userName.isNotEmpty ? _userName[0].toUpperCase() : 'D',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeCard(),
                  SizedBox(height: AppSpacing.md),
                  _buildStatsRow(),
                  SizedBox(height: AppSpacing.md),
                  _buildQuickActions(),
                  SizedBox(height: AppSpacing.md),
                  const Text(
                    'Recent Appointments',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  _buildAppointmentsList(),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: const Color(0xFF999999),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        currentIndex: _selectedIndex,
        onTap: _onNavTap,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Appointments'),
          BottomNavigationBarItem(icon: Icon(Icons.note_outlined), label: 'Case Notes'),
          BottomNavigationBarItem(icon: Icon(Icons.medication_outlined), label: 'Prescriptions'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Earnings'),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.secondaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, ${_userName.isNotEmpty ? _userName : 'Doctor'}!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Veterinary Doctor',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(child: _buildStatChip('Pending Appts', '$_pendingCount')),
        SizedBox(width: AppSpacing.sm),
        Expanded(child: _buildStatChip('Total Earned', _fmtAmt(_totalEarnings))),
        SizedBox(width: AppSpacing.sm),
        Expanded(child: _buildStatChip('Pending Pay', _fmtAmt(_pendingAmount))),
      ],
    );
  }

  Widget _buildStatChip(String label, String value) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF666666), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {'label': 'Appointments', 'icon': Icons.calendar_today, 'route': '/doctor/appointments'},
      {'label': 'Case Notes', 'icon': Icons.note_outlined, 'route': '/doctor/case-notes'},
      {'label': 'Prescriptions', 'icon': Icons.medication_outlined, 'route': '/doctor/prescriptions'},
      {'label': 'Earnings', 'icon': Icons.account_balance_wallet_outlined, 'route': '/doctor/earnings'},
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.sm,
      mainAxisSpacing: AppSpacing.sm,
      childAspectRatio: 1.5,
      children: actions.map((a) {
        return GestureDetector(
          onTap: () => Navigator.pushNamed(context, a['route'] as String),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(a['icon'] as IconData, color: AppColors.primary, size: 28),
                const SizedBox(height: 8),
                Text(
                  a['label'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAppointmentsList() {
    if (_appointments.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No appointments found.', style: TextStyle(color: Color(0xFF999999))),
        ),
      );
    }

    final recent = _appointments.take(5).toList();

    return Column(
      children: recent.map((appt) {
        final farmerEmail = (appt['farmer_email'] ?? '').toString();
        final farmerName = farmerEmail.contains('@') ? farmerEmail.split('@')[0] : farmerEmail;
        final date = _fmtDate(appt['date']);
        final status = (appt['status'] ?? '').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      farmerName,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(date, style: const TextStyle(color: Color(0xFF999999), fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor(status).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status.isNotEmpty ? status[0].toUpperCase() + status.substring(1) : '',
                  style: TextStyle(
                    color: _statusColor(status),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
