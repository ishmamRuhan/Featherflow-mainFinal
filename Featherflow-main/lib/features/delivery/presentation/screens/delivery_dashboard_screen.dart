import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/services/delivery_tracking_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DeliveryDashboardScreen extends StatefulWidget {
  const DeliveryDashboardScreen({super.key});

  @override
  State<DeliveryDashboardScreen> createState() =>
      _DeliveryDashboardScreenState();
}

class _DeliveryDashboardScreenState extends State<DeliveryDashboardScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  Timer? _locationTimer;

  String _userName = '';
  String _userId = '';
  List<Map<String, dynamic>> _orders = [];
  int _completedDeliveries = 0;
  double _totalEarnings = 0;
  double _pendingPayment = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
    _locationTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _pushLocation(),
    );
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  Future<void> _pushLocation() async {
    final active = _orders.where((o) {
      final s = (o['status'] ?? '').toString().toLowerCase();
      return s == 'intransit' || s == 'in_transit';
    }).firstOrNull;
    if (active == null || _userId.isEmpty) return;
    final orderId = active['id']?.toString() ?? '';
    if (orderId.isEmpty) return;
    // Replace 0.0, 0.0 with real coordinates from a location plugin in production.
    await DeliveryTrackingService.updateMyLocation(orderId, _userId, 0.0, 0.0);
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is Map && data['results'] != null) {
      return (data['results'] as List?) ?? [];
    }
    if (data is List) return data;
    return [];
  }

  String _fmtAmt(double amount) {
    if (amount >= 1000000) {
      return '৳${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '৳${(amount / 1000).toStringAsFixed(1)}K';
    }
    return '৳${amount.toStringAsFixed(0)}';
  }

  String _fmtDate(dynamic value) {
    if (value == null) return '--';
    try {
      final dt = DateTime.parse(value.toString());
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return value.toString();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiService.get('/auth/users/me/'),
        ApiService.get('/delivery/orders/'),
        ApiService.get('/delivery/earnings/summary/'),
      ]);

      final userRes = results[0];
      final ordersRes = results[1];
      final summaryRes = results[2];

      final userData =
          ((userRes.data as Map?)?.containsKey('data') == true
              ? (userRes.data as Map)['data']
              : userRes.data) as Map? ??
          {};
      final firstName = userData['first_name']?.toString() ?? '';
      final userId = userData['id']?.toString() ?? '';

      final rawOrders = _extractList(ordersRes.data);
      final orders = rawOrders
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final summaryData =
          ((summaryRes.data as Map?)?.containsKey('data') == true
              ? (summaryRes.data as Map)['data']
              : summaryRes.data) as Map? ??
          {};
      final completedDeliveries =
          (summaryData['completedDeliveries'] as num?)?.toInt() ?? 0;
      final totalEarnings =
          (summaryData['totalEarnings'] as num?)?.toDouble() ?? 0.0;
      final pendingPayment =
          (summaryData['pendingPayment'] as num?)?.toDouble() ?? 0.0;

      if (mounted) {
        setState(() {
          _userName = firstName;
          _userId = userId;
          _orders = orders;
          _completedDeliveries = completedDeliveries;
          _totalEarnings = totalEarnings;
          _pendingPayment = pendingPayment;
          _isLoading = false;
        });
      }
    } on DioException {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onTabTapped(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 1:
        context.go('/delivery/orders');
      case 2:
        context.go('/delivery/map');
      case 3:
        context.go('/delivery/earnings');
      case 4:
        context.go('/delivery/attendance');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: const Text(
          'Featherflow',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.secondary,
              child: Text(
                _userName.isNotEmpty ? _userName[0].toUpperCase() : 'D',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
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
                  _WelcomeCard(userName: _userName),
                  const SizedBox(height: AppSpacing.md),
                  _StatsRow(
                    completedDeliveries: _completedDeliveries,
                    totalEarnings: _totalEarnings,
                    pendingPayment: _pendingPayment,
                    fmtAmt: _fmtAmt,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _QuickActionsGrid(
                      onNavigate: (path) => context.go(path)),
                  const SizedBox(height: AppSpacing.lg),
                  const _SectionTitle(text: 'Recent Orders'),
                  const SizedBox(height: AppSpacing.sm),
                  _OrdersList(orders: _orders, fmtDate: _fmtDate),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTabTapped,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: const Color(0xFF999999),
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.local_shipping_outlined), label: 'Orders'),
          BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined), label: 'Map'),
          BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_outlined),
              label: 'Earnings'),
          BottomNavigationBarItem(
              icon: Icon(Icons.checklist_outlined), label: 'Attendance'),
        ],
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  final String userName;

  const _WelcomeCard({required this.userName});

  @override
  Widget build(BuildContext context) {
    final displayName = userName.isNotEmpty ? userName : 'Agent';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.secondaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, $displayName!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: const [
              Icon(Icons.local_shipping,
                  color: AppColors.onSecondaryContainer, size: 16),
              SizedBox(width: AppSpacing.xs),
              Text(
                'Delivery Agent',
                style: TextStyle(
                  color: AppColors.onSecondaryContainer,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int completedDeliveries;
  final double totalEarnings;
  final double pendingPayment;
  final String Function(double) fmtAmt;

  const _StatsRow({
    required this.completedDeliveries,
    required this.totalEarnings,
    required this.pendingPayment,
    required this.fmtAmt,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatChip(
            label: 'Completed',
            value: completedDeliveries.toString(),
            icon: Icons.check_circle_outline,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatChip(
            label: 'Total Earned',
            value: fmtAmt(totalEarnings),
            icon: Icons.account_balance_wallet_outlined,
            color: AppColors.secondaryContainer,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatChip(
            label: 'Pending Pay',
            value: fmtAmt(pendingPayment),
            icon: Icons.hourglass_bottom_outlined,
            color: const Color(0xFFF57C00),
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF666666),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _QuickActionItem {
  final IconData icon;
  final String label;
  final Color cardColor;
  final Color iconColor;
  final String path;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.cardColor,
    required this.iconColor,
    required this.path,
  });
}

class _QuickActionsGrid extends StatelessWidget {
  final void Function(String path) onNavigate;

  const _QuickActionsGrid({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    const items = [
      _QuickActionItem(
        icon: Icons.local_shipping_outlined,
        label: 'Orders',
        cardColor: Color(0xFFE3F2FD),
        iconColor: Color(0xFF1565C0),
        path: '/delivery/orders',
      ),
      _QuickActionItem(
        icon: Icons.map_outlined,
        label: 'Map',
        cardColor: Color(0xFFE8F5E9),
        iconColor: Color(0xFF2E7D32),
        path: '/delivery/map',
      ),
      _QuickActionItem(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Earnings',
        cardColor: Color(0xFFF3E5F5),
        iconColor: Color(0xFF6A1B9A),
        path: '/delivery/earnings',
      ),
      _QuickActionItem(
        icon: Icons.checklist_outlined,
        label: 'Attendance',
        cardColor: Color(0xFFFFF3E0),
        iconColor: Color(0xFFE65100),
        path: '/delivery/attendance',
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.3,
      children: items
          .map(
            (item) => GestureDetector(
              onTap: () => onNavigate(item.path),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: item.cardColor,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(
                    color: item.iconColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.icon, color: item.iconColor, size: 32),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      item.label,
                      style: TextStyle(
                        color: item.iconColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.15,
      ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  final String Function(dynamic) fmtDate;

  const _OrdersList({required this.orders, required this.fmtDate});

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFF57C00);
      case 'in_transit':
      case 'intransit':
        return const Color(0xFF1565C0);
      case 'delivered':
        return const Color(0xFF2E7D32);
      case 'cancelled':
        return const Color(0xFF757575);
      default:
        return const Color(0xFF757575);
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'in_transit':
      case 'intransit':
        return 'In Transit';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: AppRadius.lgAll,
        ),
        child: const Center(
          child: Text(
            'No orders yet',
            style: TextStyle(color: Color(0xFF999999), fontSize: 14),
          ),
        ),
      );
    }

    return Column(
      children: orders.map((order) {
        final pickup = order['pickup_location']?.toString() ?? '--';
        final delivery = order['delivery_location']?.toString() ?? '--';
        final status = order['status']?.toString() ?? 'pending';
        final fee = (order['delivery_fee'] as num?)?.toDouble() ?? 0.0;
        final date = order['created_at'];
        final statusColor = _statusColor(status);

        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: const Color(0xFFE0E0E0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$pickup → $delivery',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: AppRadius.fullAll,
                    ),
                    child: Text(
                      _statusLabel(status),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Text(
                    '৳${fee.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColors.secondaryContainer,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    fmtDate(date),
                    style: const TextStyle(
                      color: Color(0xFF999999),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
