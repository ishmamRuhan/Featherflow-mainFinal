import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/services/notification_service.dart';
import 'package:featherflow/core/theme/theme.dart';
import 'package:featherflow/core/l10n/app_localizations.dart';
import 'package:featherflow/core/l10n/language_notifier.dart';
import 'package:featherflow/core/l10n/language_dialog.dart';

class FarmerDashboardScreen extends StatefulWidget {
  const FarmerDashboardScreen({super.key});

  @override
  State<FarmerDashboardScreen> createState() => _FarmerDashboardScreenState();
}

class _FarmerDashboardScreenState extends State<FarmerDashboardScreen> {
  int _selectedIndex = 0;

  String _userName = '';
  String _userId = '';
  String _farmName = '';
  int _totalBirds = 0;
  int _activeBatches = 0;

  Future<void> _showCreateFarmSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CreateFarmSheet(
        onSaved: () {
          Navigator.pop(ctx);
          _loadData();
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    if (!LanguageNotifier.instance.hasShownInitialDialog) {
      LanguageNotifier.instance.markInitialDialogShown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showLanguageDialog(context, dismissible: false);
      });
    }
  }

  Future<void> _loadData() async {
    try {
      final userRes = await ApiService.get('/auth/users/me/');
      final userData = ((userRes.data as Map)['data'] as Map?) ?? {};
      final firstName = userData['first_name']?.toString() ?? '';
      final userId = userData['id']?.toString() ?? '';

      final farmsRes = await ApiService.get('/farm/farms/');
      final farmsRaw = farmsRes.data as Map;
      final farmsData = (farmsRaw['data'] as Map?) ?? farmsRaw;
      final farms = (farmsData['results'] as List?) ?? [];

      String farmName = '';
      int totalBirds = 0;
      int activeBatches = 0;

      if (farms.isNotEmpty) {
        final farm = farms[0] as Map;
        farmName = farm['name']?.toString() ?? '';
        final farmId = farm['id']?.toString() ?? '';

        if (farmId.isNotEmpty) {
          final statsRes =
              await ApiService.get('/farm/farms/$farmId/statistics/');
          final stats =
              ((statsRes.data as Map)['data'] as Map?) ?? {};
          totalBirds = (stats['total_capacity'] as num?)?.toInt() ?? 0;
          activeBatches = (stats['active_batches'] as num?)?.toInt() ?? 0;
        }
      }

      if (mounted) {
        setState(() {
          _userName = firstName;
          _userId = userId;
          _farmName = farmName;
          _totalBirds = totalBirds;
          _activeBatches = activeBatches;
        });
      }
    } on DioException {
      // silently fail – keep defaults
    }
  }

  void _onTabTapped(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 1:
        context.go('/farmer/disease-detection');
      case 2:
        context.go('/farmer/cost-management');
      case 3:
        context.go('/community');
      case 4:
        context.go('/farmer/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isBn = LanguageNotifier.instance.isBengali;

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
          GestureDetector(
            onTap: () => showLanguageDialog(context, dismissible: true),
            child: Container(
              margin: const EdgeInsets.only(right: AppSpacing.xs),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: AppRadius.fullAll,
                border: Border.all(color: Colors.white38),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, color: Colors.white, size: 13),
                  const SizedBox(width: 3),
                  Text(
                    isBn ? 'বাং' : 'EN',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _NotifBell(userId: _userId),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: GestureDetector(
              onTap: () => context.go('/farmer/profile'),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.secondary,
                child: Text(
                  _userName.isNotEmpty
                      ? _userName[0].toUpperCase()
                      : 'F',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateFarmSheet,
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('Create Farm',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_farmName.isEmpty) ...[
              GestureDetector(
                onTap: _showCreateFarmSheet,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.12),
                    borderRadius: AppRadius.lgAll,
                    border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.agriculture,
                          color: AppColors.primary, size: 24),
                      const SizedBox(width: AppSpacing.md),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('No Farm Yet',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppColors.primary)),
                            Text('Tap here or use the button below to create your farm.',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.black54)),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios,
                          size: 14, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
            ],
            _WelcomeCard(
              userName: _userName,
              farmName: _farmName,
              totalBirds: _totalBirds,
            ),
            const SizedBox(height: AppSpacing.md),
            _ProBannerCard(onTap: () => context.go('/subscription')),
            const SizedBox(height: AppSpacing.md),
            _QuickActionsGrid(onNavigate: (path) => context.go(path)),
            const SizedBox(height: AppSpacing.lg),
            _SectionTitle(text: l.recentAlerts),
            const SizedBox(height: AppSpacing.sm),
            const _RecentAlertsList(),
            const SizedBox(height: AppSpacing.lg),
            _SectionTitle(text: l.farmStats),
            const SizedBox(height: AppSpacing.sm),
            _FarmStatsRow(
              totalBirds: _totalBirds,
              activeBatches: _activeBatches,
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
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.home), label: l.home),
          BottomNavigationBarItem(
              icon: const Icon(Icons.biotech), label: l.detect),
          BottomNavigationBarItem(
              icon: const Icon(Icons.attach_money), label: l.cost),
          BottomNavigationBarItem(
              icon: const Icon(Icons.people), label: l.community),
          BottomNavigationBarItem(
              icon: const Icon(Icons.person), label: l.profile),
        ],
      ),
    );
  }
}

// ── Welcome Card ─────────────────────────────────────────────────────────────

class _WelcomeCard extends StatelessWidget {
  final String userName;
  final String farmName;
  final int totalBirds;

  const _WelcomeCard({
    required this.userName,
    required this.farmName,
    required this.totalBirds,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isBn = l.locale.languageCode == 'bn';
    final displayName = userName.isNotEmpty ? userName : 'Farmer';
    final displayFarm = farmName.isNotEmpty ? farmName : '--';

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
            '${l.welcomeBack}, $displayName!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Icon(Icons.agriculture,
                  color: AppColors.onSecondaryContainer, size: 16),
              const SizedBox(width: AppSpacing.xs),
              Text(
                displayFarm,
                style: const TextStyle(
                  color: AppColors.onSecondaryContainer,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.scatter_plot,
                  color: AppColors.secondary, size: 16),
              const SizedBox(width: AppSpacing.xs),
              Text(
                isBn
                    ? '$totalBirds পাখি'
                    : '$totalBirds Birds',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Pro Banner ────────────────────────────────────────────────────────────────

class _ProBannerCard extends StatelessWidget {
  final VoidCallback onTap;

  const _ProBannerCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF00695C), AppColors.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: AppRadius.lgAll,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: AppRadius.smAll,
              ),
              child: const Icon(
                Icons.workspace_premium,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.becomeProFarmer,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.proFarmerSubtitle,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                color: Colors.white70, size: 14),
          ],
        ),
      ),
    );
  }
}

// ── Quick Actions ─────────────────────────────────────────────────────────────

class _QuickActionsGrid extends StatelessWidget {
  final void Function(String path) onNavigate;

  const _QuickActionsGrid({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = [
      _QuickActionItem(
        icon: Icons.biotech,
        label: l.diseaseDetectionGrid,
        cardColor: const Color(0xFFE3F2FD),
        iconColor: const Color(0xFF1565C0),
        path: '/farmer/disease-detection',
      ),
      _QuickActionItem(
        icon: Icons.attach_money,
        label: l.costManagementGrid,
        cardColor: const Color(0xFFF3E5F5),
        iconColor: const Color(0xFF6A1B9A),
        path: '/farmer/cost-management',
      ),
      _QuickActionItem(
        icon: Icons.medical_services,
        label: l.findVetGrid,
        cardColor: const Color(0xFFE8F5E9),
        iconColor: const Color(0xFF2E7D32),
        path: '/farmer/vet-map',
      ),
      _QuickActionItem(
        icon: Icons.forum_outlined,
        label: l.communityGrid,
        cardColor: const Color(0xFFFFF3E0),
        iconColor: const Color(0xFFE65100),
        path: '/community',
      ),
      _QuickActionItem(
        icon: Icons.grass,
        label: l.feedManagementGrid,
        cardColor: const Color(0xFFE0F2F1),
        iconColor: const Color(0xFF00695C),
        path: '/farmer/feed-management',
      ),
      _QuickActionItem(
        icon: Icons.people,
        label: l.laborManagementGrid,
        cardColor: const Color(0xFFE8EAF6),
        iconColor: const Color(0xFF283593),
        path: '/farmer/labor',
      ),
      _QuickActionItem(
        icon: Icons.local_pharmacy,
        label: l.pharmacyGrid,
        cardColor: const Color(0xFFFFEBEE),
        iconColor: const Color(0xFFC62828),
        path: '/farmer/pharmacy',
      ),
      _QuickActionItem(
        icon: Icons.article,
        label: l.articlesGrid,
        cardColor: const Color(0xFFFFF8E1),
        iconColor: const Color(0xFFF57F17),
        path: '/paper-portal',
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
          .map((item) => _QuickActionCard(item: item, onNavigate: onNavigate))
          .toList(),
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

class _QuickActionCard extends StatelessWidget {
  final _QuickActionItem item;
  final void Function(String path) onNavigate;

  const _QuickActionCard({required this.item, required this.onNavigate});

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

// ── Section title ─────────────────────────────────────────────────────────────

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

// ── Recent Alerts ─────────────────────────────────────────────────────────────

class _AlertData {
  final IconData icon;
  final Color iconColor;
  final Color cardColor;
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) subtitle;
  final String Function(AppLocalizations) time;

  const _AlertData({
    required this.icon,
    required this.iconColor,
    required this.cardColor,
    required this.title,
    required this.subtitle,
    required this.time,
  });
}

class _RecentAlertsList extends StatelessWidget {
  const _RecentAlertsList();

  static final _alerts = <_AlertData>[
    _AlertData(
      icon: Icons.warning_amber_rounded,
      iconColor: const Color(0xFFF57C00),
      cardColor: const Color(0xFFFFF8E1),
      title: (l) => l.alertLowFeed,
      subtitle: (l) => l.alertLowFeedDesc,
      time: (l) => l.timeAgo2h,
    ),
    _AlertData(
      icon: Icons.health_and_safety,
      iconColor: const Color(0xFFC62828),
      cardColor: const Color(0xFFFFEBEE),
      title: (l) => l.alertHealth,
      subtitle: (l) => l.alertHealthDesc,
      time: (l) => l.timeAgo5h,
    ),
    _AlertData(
      icon: Icons.check_circle,
      iconColor: const Color(0xFF2E7D32),
      cardColor: const Color(0xFFE8F5E9),
      title: (l) => l.alertVaccination,
      subtitle: (l) => l.alertVaccinationDesc,
      time: (l) => l.timeAgo1d,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _alerts.map((a) => _AlertCard(alert: a)).toList(),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final _AlertData alert;

  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: alert.cardColor,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: alert.iconColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(alert.icon, color: alert.iconColor, size: 24),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title(l),
                  style: const TextStyle(
                    color: Color(0xFF1A1A1A),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  alert.subtitle(l),
                  style: const TextStyle(
                    color: Color(0xFF666666),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            alert.time(l),
            style: const TextStyle(color: Color(0xFF999999), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ── Farm Stats ────────────────────────────────────────────────────────────────

class _FarmStatsRow extends StatelessWidget {
  final int totalBirds;
  final int activeBatches;

  const _FarmStatsRow({
    required this.totalBirds,
    required this.activeBatches,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: l.totalBirds,
            value: totalBirds.toString(),
            icon: Icons.scatter_plot,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatCard(
            label: l.activeBatches,
            value: activeBatches.toString(),
            icon: Icons.layers,
            color: AppColors.secondaryContainer,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatCard(
            label: l.healthStatus,
            value: l.good,
            icon: Icons.favorite,
            color: const Color(0xFF2E7D32),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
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

// ── Create Farm Sheet ─────────────────────────────────────────────────────────

class _CreateFarmSheet extends StatefulWidget {
  final VoidCallback onSaved;
  const _CreateFarmSheet({required this.onSaved});

  @override
  State<_CreateFarmSheet> createState() => _CreateFarmSheetState();
}

class _CreateFarmSheetState extends State<_CreateFarmSheet> {
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  String _farmType = 'smallholder';
  bool _saving = false;
  String? _nameError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String hint, {String? errorText}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
        errorText: errorText,
        filled: true,
        fillColor: const Color(0xFFF7FAF8),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.red)),
      );

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Farm name is required');
      return;
    }
    setState(() { _saving = true; _nameError = null; });
    try {
      await ApiService.post('/farm/farms/', data: {
        'name': name,
        'type_of_farm': _farmType,
        'address': _addressCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'country': 'Bangladesh',
      });
      if (mounted) widget.onSaved();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ApiService.errorMessage(e)),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Create Farm',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Farm Name *',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('e.g. Green Valley Farm', errorText: _nameError),
                onChanged: (_) { if (_nameError != null) setState(() => _nameError = null); },
              ),
              const SizedBox(height: 14),
              const Text('Farm Type',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _farmType,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('Select type'),
                items: const [
                  DropdownMenuItem(value: 'smallholder', child: Text('Smallholder')),
                  DropdownMenuItem(value: 'commercial', child: Text('Commercial')),
                  DropdownMenuItem(value: 'research', child: Text('Research')),
                ],
                onChanged: (v) => setState(() => _farmType = v ?? _farmType),
              ),
              const SizedBox(height: 14),
              const Text('Address',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextField(
                controller: _addressCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('Street address (optional)'),
              ),
              const SizedBox(height: 14),
              const Text('City',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextField(
                controller: _cityCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('e.g. Dhaka'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _saving
                      ? const SizedBox(height: 18, width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Create Farm',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotifBell extends StatelessWidget {
  final String userId;
  const _NotifBell({required this.userId});

  @override
  Widget build(BuildContext context) {
    if (userId.isEmpty) {
      return IconButton(
        onPressed: () {},
        icon: const Icon(Icons.notifications_outlined,
            color: Colors.white, size: 24),
      );
    }
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: NotificationService.streamNotifications(userId),
      builder: (ctx, snap) {
        if (snap.hasError) {
          return IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_outlined,
                color: Colors.white, size: 24),
          );
        }
        final unread = (snap.data ?? [])
            .where((n) => n['read'] == false)
            .length;
        return Stack(
          children: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_outlined,
                  color: Colors.white, size: 24),
            ),
            if (unread > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
