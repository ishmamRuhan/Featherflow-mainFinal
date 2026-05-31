import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class ResearchDiseasesScreen extends StatefulWidget {
  const ResearchDiseasesScreen({super.key});

  @override
  State<ResearchDiseasesScreen> createState() => _ResearchDiseasesScreenState();
}

class _ResearchDiseasesScreenState extends State<ResearchDiseasesScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _diseases = [];
  List<Map<String, dynamic>> _categories = [];
  int? _selectedCategoryId;
  String _search = '';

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

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.get('/disease/diseases/'),
        ApiService.get('/disease/categories/'),
      ]);
      final raw0 = (results[0].data as Map?)?['data'] ?? results[0].data;
      final raw1 = (results[1].data as Map?)?['data'] ?? results[1].data;
      setState(() {
        _diseases = _extractList(raw0).cast<Map<String, dynamic>>();
        _categories = _extractList(raw1).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filtered {
    var list = _diseases;
    if (_selectedCategoryId != null) {
      list = list.where((d) => d['category'] == _selectedCategoryId).toList();
    }
    if (_search.trim().isNotEmpty) {
      final q = _search.toLowerCase();
      list = list.where((d) =>
        d['name']?.toString().toLowerCase().contains(q) == true ||
        d['symptoms']?.toString().toLowerCase().contains(q) == true,
      ).toList();
    }
    return list;
  }

  void _showDetail(Map<String, dynamic> disease) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DiseaseDetailSheet(disease: disease),
    );
  }

  String _categoryName(dynamic catId) {
    try {
      return _categories.firstWhere((c) => c['id'] == catId)['name']?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Disease & Cure Updates',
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
                  // Stats row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary.withOpacity(0.9), AppColors.primary],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(label: 'Diseases', value: _diseases.length.toString()),
                        Container(width: 1, height: 32, color: Colors.white24),
                        _StatItem(label: 'Categories', value: _categories.length.toString()),
                        Container(width: 1, height: 32, color: Colors.white24),
                        _StatItem(label: 'Filtered', value: _filtered.length.toString()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Search
                  TextField(
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search diseases or symptoms...',
                      hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, size: 20, color: Colors.black38),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary)),
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                  const SizedBox(height: 12),

                  // Category filter
                  if (_categories.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All',
                            selected: _selectedCategoryId == null,
                            onTap: () => setState(() => _selectedCategoryId = null),
                          ),
                          ..._categories.map((cat) => _FilterChip(
                            label: cat['name']?.toString() ?? '',
                            selected: _selectedCategoryId == cat['id'],
                            onTap: () => setState(() =>
                              _selectedCategoryId = _selectedCategoryId == cat['id'] ? null : cat['id'] as int?),
                          )),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),

                  if (_filtered.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text('No diseases found', style: TextStyle(color: Colors.black38, fontSize: 15)),
                      ),
                    )
                  else
                    ..._filtered.map((disease) => GestureDetector(
                      onTap: () => _showDetail(disease),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.coronavirus_outlined, color: Colors.red, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            disease['name']?.toString() ?? '',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.black87),
                                          ),
                                        ),
                                        if (disease['category'] != null && _categoryName(disease['category']).isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary.withOpacity(0.08),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(_categoryName(disease['category']),
                                                style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w600)),
                                          ),
                                      ],
                                    ),
                                    if (disease['symptoms'] != null && disease['symptoms'].toString().isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        disease['symptoms'].toString(),
                                        style: const TextStyle(fontSize: 12, color: Colors.black45, height: 1.4),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Row(children: [
                                      if (disease['treatment'] != null && disease['treatment'].toString().isNotEmpty)
                                        _MiniTag(Icons.medical_services_outlined, 'Treatment available', Colors.green),
                                      if (disease['prevention'] != null && disease['prevention'].toString().isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        _MiniTag(Icons.shield_outlined, 'Prevention', Colors.blue),
                                      ],
                                    ]),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: Colors.black26, size: 20),
                            ],
                          ),
                        ),
                      ),
                    )),
                ],
              ),
            ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.primary : Colors.grey.shade200),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Colors.black54,
            )),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MiniTag(this.icon, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 11, color: color),
      const SizedBox(width: 3),
      Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w500)),
    ]);
  }
}

class _DiseaseDetailSheet extends StatelessWidget {
  final Map<String, dynamic> disease;
  const _DiseaseDetailSheet({required this.disease});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.80,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)))),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48, height: 48,
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.coronavirus_outlined, color: Colors.red, size: 26),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(disease['name']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.black87)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (disease['symptoms'] != null && disease['symptoms'].toString().isNotEmpty)
                    _Section(
                      icon: Icons.sick_outlined,
                      title: 'Symptoms',
                      content: disease['symptoms'].toString(),
                      color: Colors.orange,
                    ),
                  if (disease['treatment'] != null && disease['treatment'].toString().isNotEmpty)
                    _Section(
                      icon: Icons.medical_services_outlined,
                      title: 'Treatment',
                      content: disease['treatment'].toString(),
                      color: AppColors.primary,
                    ),
                  if (disease['prevention'] != null && disease['prevention'].toString().isNotEmpty)
                    _Section(
                      icon: Icons.shield_outlined,
                      title: 'Prevention',
                      content: disease['prevention'].toString(),
                      color: const Color(0xFF2196F3),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;
  final Color color;
  const _Section({required this.icon, required this.title, required this.content, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: color)),
          ]),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.5)),
        ],
      ),
    );
  }
}
