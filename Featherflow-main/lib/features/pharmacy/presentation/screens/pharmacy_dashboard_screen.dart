import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class PharmacyDashboardScreen extends StatefulWidget {
  const PharmacyDashboardScreen({super.key});

  @override
  State<PharmacyDashboardScreen> createState() =>
      _PharmacyDashboardScreenState();
}

class _PharmacyDashboardScreenState extends State<PharmacyDashboardScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;

  String _userName = '';
  List<Map<String, dynamic>> _orders = [];
  int _inStock = 0;
  int _lowStock = 0;
  int _outOfStock = 0;
  double _totalStockValue = 0.0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map && data['results'] is List) return data['results'] as List;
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

  String _fmtDate(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString();
    if (s.length >= 10) return s.substring(0, 10);
    return s;
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.get('/auth/users/me/'),
        ApiService.get('/pharmacy/orders/'),
        ApiService.get('/pharmacy/inventory/summary/'),
      ]);

      final userRes = results[0];
      final ordersRes = results[1];
      final inventoryRes = results[2];

      final userData = ((userRes.data as Map)['data'] as Map?) ?? {};
      final firstName = userData['first_name']?.toString() ?? '';

      final rawOrders = _extractList(ordersRes.data);
      final orders =
          rawOrders.map((e) => Map<String, dynamic>.from(e as Map)).toList();

      final invData =
          ((inventoryRes.data as Map)['data'] as Map?) ?? {};
      final inStock = (invData['inStockCount'] as num?)?.toInt() ?? 0;
      final lowStock = (invData['lowStockCount'] as num?)?.toInt() ?? 0;
      final outOfStock = (invData['outOfStockCount'] as num?)?.toInt() ?? 0;
      final totalStockValue =
          (invData['totalStockValue'] as num?)?.toDouble() ?? 0.0;

      if (mounted) {
        setState(() {
          _userName = firstName;
          _orders = orders;
          _inStock = inStock;
          _lowStock = lowStock;
          _outOfStock = outOfStock;
          _totalStockValue = totalStockValue;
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
        context.go('/pharmacy/inventory');
      case 2:
        context.go('/pharmacy/orders');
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
                _userName.isNotEmpty ? _userName[0].toUpperCase() : 'P',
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
                    inStock: _inStock,
                    lowStock: _lowStock,
                    pendingCount:
                        _orders.where((o) => o['status'] == 'pending').length,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _QuickActionsGrid(onNavigate: (path) => context.go(path)),
                  const SizedBox(height: AppSpacing.lg),
                  const _SectionTitle(text: 'Recent Orders'),
                  const SizedBox(height: AppSpacing.sm),
                  _OrdersList(
                    orders: _orders,
                    fmtAmt: _fmtAmt,
                    fmtDate: _fmtDate,
                  ),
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
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Inventory',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Orders',
          ),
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
    final displayName = userName.isNotEmpty ? userName : 'Pharmacy';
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
          const Row(
            children: [
              Icon(Icons.local_pharmacy,
                  color: AppColors.onSecondaryContainer, size: 16),
              SizedBox(width: AppSpacing.xs),
              Text(
                'Pharmacy Partner',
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
  final int inStock;
  final int lowStock;
  final int pendingCount;

  const _StatsRow({
    required this.inStock,
    required this.lowStock,
    required this.pendingCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatChip(
            label: 'In Stock',
            value: inStock.toString(),
            color: const Color(0xFF2E7D32),
            badge: false,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatChip(
            label: 'Low Stock',
            value: lowStock.toString(),
            color: const Color(0xFFF57C00),
            badge: lowStock > 0,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatChip(
            label: 'Pending',
            value: pendingCount.toString(),
            color: AppColors.primary,
            badge: false,
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool badge;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
    required this.badge,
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
          Stack(
            clipBehavior: Clip.none,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (badge)
                Positioned(
                  top: -4,
                  right: -8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF57C00),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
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

class _QuickActionsGrid extends StatelessWidget {
  final void Function(String path) onNavigate;

  const _QuickActionsGrid({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    const items = [
      _ActionItem(
        icon: Icons.inventory_2_outlined,
        label: 'Inventory',
        cardColor: Color(0xFFE8F5E9),
        iconColor: Color(0xFF2E7D32),
        path: '/pharmacy/inventory',
      ),
      _ActionItem(
        icon: Icons.receipt_long_outlined,
        label: 'Orders',
        cardColor: Color(0xFFE3F2FD),
        iconColor: Color(0xFF1565C0),
        path: '/pharmacy/orders',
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
          .map((item) => _ActionCard(item: item, onNavigate: onNavigate))
          .toList(),
    );
  }
}

class _ActionItem {
  final IconData icon;
  final String label;
  final Color cardColor;
  final Color iconColor;
  final String path;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.cardColor,
    required this.iconColor,
    required this.path,
  });
}

class _ActionCard extends StatelessWidget {
  final _ActionItem item;
  final void Function(String path) onNavigate;

  const _ActionCard({required this.item, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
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
  final String Function(double) fmtAmt;
  final String Function(dynamic) fmtDate;

  const _OrdersList({
    required this.orders,
    required this.fmtAmt,
    required this.fmtDate,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(
          child: Text(
            'No orders yet.',
            style: TextStyle(color: Color(0xFF999999), fontSize: 14),
          ),
        ),
      );
    }
    return Column(
      children: orders
          .map((order) => _OrderRow(
                order: order,
                fmtAmt: fmtAmt,
                fmtDate: fmtDate,
              ))
          .toList(),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final Map<String, dynamic> order;
  final String Function(double) fmtAmt;
  final String Function(dynamic) fmtDate;

  const _OrderRow({
    required this.order,
    required this.fmtAmt,
    required this.fmtDate,
  });

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFF57C00);
      case 'processing':
        return const Color(0xFF1565C0);
      case 'shipped':
        return const Color(0xFF6A1B9A);
      case 'delivered':
        return const Color(0xFF2E7D32);
      case 'cancelled':
        return const Color(0xFF757575);
      default:
        return const Color(0xFF757575);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = (order['status'] ?? '').toString();
    final farmerEmail = (order['farmer_email'] ?? '').toString();
    final items = (order['items'] as List?) ?? [];
    final totalAmount = (order['total_amount'] as num?)?.toDouble() ?? 0.0;
    final createdAt = order['created_at'];
    final statusColor = _statusColor(status);
    final statusLabel = status.isNotEmpty
        ? status[0].toUpperCase() + status.substring(1)
        : '—';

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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  farmerEmail,
                  style: const TextStyle(
                    color: Color(0xFF1A1A1A),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${items.length} item${items.length == 1 ? '' : 's'}  •  ${fmtDate(createdAt)}',
                  style: const TextStyle(
                    color: Color(0xFF999999),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmtAmt(totalAmount),
                style: const TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.fullAll,
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
