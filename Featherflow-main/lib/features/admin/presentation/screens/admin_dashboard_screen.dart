import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/theme/theme.dart';
import 'package:featherflow/core/services/api_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _isLoading = true;
  int _selectedIndex = 0;

  String _userName = '';
  List<Map<String, dynamic>> _users = [];
  int _totalUsers = 0;
  int _doctorCount = 0;
  int _farmerCount = 0;
  int _deliveryCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<Map<String, dynamic>> _extractList(dynamic data) {
    if (data is Map && data.containsKey('results')) {
      return List<Map<String, dynamic>>.from(data['results']);
    } else if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    return [];
  }

  String _fmtDate(dynamic dt) {
    if (dt == null) return '--';
    try {
      final parsed = DateTime.parse(dt.toString());
      return '${parsed.year.toString().padLeft(4, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return '--';
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiService.get('/auth/users/me/'),
        ApiService.get('/auth/users/'),
      ]);

      final meRes = results[0];
      final usersRes = results[1];

      final meData = meRes.data['data'];
      _userName = meData['first_name']?.toString() ?? '';

      _totalUsers = (usersRes.data['count'] ?? 0) as int;
      _users = _extractList(usersRes.data);

      _doctorCount = _users.where((u) => u['role'] == 'doctor').length;
      _farmerCount = _users.where((u) => u['role'] == 'farmer').length;
      _deliveryCount = _users.where((u) => u['role'] == 'delivery').length;
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  Color _roleBadgeColor(String? role) {
    switch (role) {
      case 'doctor':
        return Colors.blue;
      case 'farmer':
        return Colors.green;
      case 'delivery':
        return Colors.orange;
      case 'pharmacy':
        return Colors.purple;
      case 'admin':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, ${_userName.isNotEmpty ? _userName : 'Admin'}!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Administrator',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _buildStatChip('Total Users', _totalUsers),
        const SizedBox(width: AppSpacing.sm),
        _buildStatChip('Doctors', _doctorCount),
        const SizedBox(width: AppSpacing.sm),
        _buildStatChip('Farmers', _farmerCount),
      ],
    );
  }

  Widget _buildStatChip(String label, int value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.secondary.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.secondary.withValues(alpha: 0.18)),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.hint,
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {'label': 'Users', 'icon': Icons.people_outlined, 'route': '/admin/users'},
      {'label': 'Doctors', 'icon': Icons.medical_services_outlined, 'route': '/admin/doctors'},
      {'label': 'Delivery', 'icon': Icons.local_shipping_outlined, 'route': '/admin/delivery'},
      {'label': 'Pharmacy', 'icon': Icons.local_pharmacy_outlined, 'route': '/admin/pharmacy'},
      {'label': 'Content', 'icon': Icons.article_outlined, 'route': '/admin/content'},
      {'label': 'Finance', 'icon': Icons.account_balance_outlined, 'route': '/admin/finance'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: actions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.1,
          ),
          itemBuilder: (context, index) {
            final action = actions[index];
            return GestureDetector(
              onTap: () => context.go(action['route'] as String),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.secondary.withValues(alpha: 0.18)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      action['icon'] as IconData,
                      color: AppColors.secondary,
                      size: 28,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      action['label'] as String,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentUsers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Users',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ..._users.map((user) {
          final email = user['email']?.toString() ?? '';
          final displayEmail = email.contains('@') ? email.split('@').first : email;
          final role = user['role']?.toString();
          final joined = _fmtDate(user['created_at']);
          return Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.secondary.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    displayEmail,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: _roleBadgeColor(role).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    role ?? 'unknown',
                    style: TextStyle(
                      color: _roleBadgeColor(role),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  joined,
                  style: const TextStyle(
                    color: AppColors.hint,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final userInitial = _userName.isNotEmpty ? _userName[0].toUpperCase() : 'A';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Featherflow',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.secondary,
              child: Text(
                userInitial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeCard(),
                  const SizedBox(height: AppSpacing.md),
                  _buildStatsRow(),
                  const SizedBox(height: AppSpacing.lg),
                  _buildQuickActions(),
                  const SizedBox(height: AppSpacing.lg),
                  _buildRecentUsers(),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: const Color(0xFF999999),
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        elevation: 8,
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 0:
              break;
            case 1:
              context.go('/admin/users');
              break;
            case 2:
              context.go('/admin/doctors');
              break;
            case 3:
              context.go('/admin/delivery');
              break;
            case 4:
              context.go('/admin/finance');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outlined),
            label: 'Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.medical_services_outlined),
            label: 'Doctors',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_shipping_outlined),
            label: 'Delivery',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_outlined),
            label: 'Finance',
          ),
        ],
      ),
    );
  }
}
