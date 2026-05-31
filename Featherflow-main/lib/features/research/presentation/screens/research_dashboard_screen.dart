import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/theme/theme.dart';
import 'package:featherflow/core/services/api_service.dart';

class ResearchDashboardScreen extends StatefulWidget {
  const ResearchDashboardScreen({super.key});

  @override
  State<ResearchDashboardScreen> createState() =>
      _ResearchDashboardScreenState();
}

class _ResearchDashboardScreenState extends State<ResearchDashboardScreen> {
  bool _isLoading = true;
  String _userName = 'R';
  List<Map<String, dynamic>> _articles = [];
  List<Map<String, dynamic>> _categories = [];
  int _totalCount = 0;
  int _featuredCount = 0;
  int _categoryCount = 0;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is Map && data['results'] is List) {
      return data['results'] as List<dynamic>;
    }
    if (data is List) return data;
    return [];
  }

  int _extractCount(dynamic data) {
    return (data is Map ? data['count'] as int? : null) ?? 0;
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.get('/auth/users/me/'),
        ApiService.get('/research/articles/'),
        ApiService.get('/research/categories/'),
      ]);

      final userData = results[0].data['data'] ?? results[0].data;
      final articlesData = results[1].data;
      final categoriesData = results[2].data;

      final articlesList = _extractList(articlesData)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final categoriesList = _extractList(categoriesData)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      setState(() {
        _userName = (userData['first_name'] as String?)?.isNotEmpty == true
            ? userData['first_name'] as String
            : 'R';
        _articles = articlesList;
        _categories = categoriesList;
        _totalCount = _extractCount(articlesData);
        _featuredCount =
            articlesList.where((a) => a['is_featured'] == true).length;
        _categoryCount = _extractCount(categoriesData);
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Color _categoryColor(String? categoryName) {
    if (_categories.isEmpty) return AppColors.secondary;
    final match = _categories.firstWhere(
      (c) => c['name'] == categoryName,
      orElse: () => {},
    );
    final colorHex = match['color'] as String?;
    if (colorHex != null && colorHex.isNotEmpty) {
      try {
        return Color(
            int.parse(colorHex.replaceFirst('#', '0xFF')));
      } catch (_) {}
    }
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Featherflow',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.secondary,
              child: Text(
                _userName.isNotEmpty ? _userName[0].toUpperCase() : 'R',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
      backgroundColor: Colors.white,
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
                  const SizedBox(height: AppSpacing.md),
                  _buildQuickActions(),
                  const SizedBox(height: AppSpacing.md),
                  _buildRecentArticles(),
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
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) context.push('/research/papers');
          if (index == 2) context.push('/research/new-paper');
          if (index == 3) context.push('/research/diseases');
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.article_outlined),
            label: 'Papers',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: 'New',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.science_outlined),
            label: 'Diseases',
          ),
        ],
      ),
    );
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
            'Welcome, $_userName!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Research Contributor',
            style: TextStyle(
              color: AppColors.onPrimaryContainer,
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
        _buildStatChip('Articles', _totalCount),
        const SizedBox(width: AppSpacing.sm),
        _buildStatChip('Featured', _featuredCount),
        const SizedBox(width: AppSpacing.sm),
        _buildStatChip('Categories', _categoryCount),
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
              '$value',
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
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {
        'label': 'Papers',
        'icon': Icons.article_outlined,
        'route': '/research/papers',
      },
      {
        'label': 'New Paper',
        'icon': Icons.add_circle_outline,
        'route': '/research/new-paper',
      },
      {
        'label': 'Diseases',
        'icon': Icons.science_outlined,
        'route': '/research/diseases',
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
        childAspectRatio: 2.2,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return GestureDetector(
          onTap: () => context.push(action['route'] as String),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.secondary.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Icon(
                  action['icon'] as IconData,
                  color: AppColors.secondary,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  action['label'] as String,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecentArticles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Articles',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_articles.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'No articles found.',
                style: TextStyle(color: AppColors.hint),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _articles.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final article = _articles[index];
              final categoryName = article['category_name'] as String?;
              final readTime = article['read_time_minutes'];
              final isVerified = article['is_verified'] == true;
              final catColor = _categoryColor(categoryName);

              return Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.secondary.withValues(alpha: 0.18)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article['title'] as String? ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              if (categoryName != null &&
                                  categoryName.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xxs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: catColor.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(
                                        AppRadius.full),
                                    border: Border.all(
                                      color: catColor.withOpacity(0.5),
                                    ),
                                  ),
                                  child: Text(
                                    categoryName,
                                    style: TextStyle(
                                      color: catColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                              ],
                              if (readTime != null) ...[
                                Text(
                                  '$readTime min read',
                                  style: const TextStyle(
                                    color: AppColors.hint,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: AppSpacing.sm),
                      const Icon(
                        Icons.verified,
                        color: AppColors.secondary,
                        size: 18,
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
