import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/theme/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _roleRoutes = {
    'farmer': AppRoutes.farmerDashboard,
    'doctor': AppRoutes.doctorDashboard,
    'delivery': AppRoutes.deliveryDashboard,
    'pharmacy': AppRoutes.pharmacyDashboard,
    'researcher': AppRoutes.researchDashboard,
    'admin': AppRoutes.adminDashboard,
    'laborer': AppRoutes.farmerDashboard,
  };

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), _checkAuth);
  }

  Future<void> _checkAuth() async {
    if (!mounted) return;
    final isLoggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (isLoggedIn) {
      final user = await AuthService.me();
      if (!mounted) return;
      final role = user?['role'] as String? ?? 'farmer';
      context.go(_roleRoutes[role] ?? AppRoutes.farmerDashboard);
    } else {
      context.go(AppRoutes.onboarding);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.egg_alt,
                    color: AppColors.secondary,
                    size: 100,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Featherflow',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Smart Poultry Management',
                    style: TextStyle(
                      color: AppColors.hint,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              bottom: AppSpacing.xxl,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.secondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
