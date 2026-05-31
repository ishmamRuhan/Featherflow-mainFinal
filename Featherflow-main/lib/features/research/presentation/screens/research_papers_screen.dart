import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class ResearchPapersScreen extends StatefulWidget {
  const ResearchPapersScreen({super.key});

  @override
  State<ResearchPapersScreen> createState() => _ResearchPapersScreenState();
}

class _ResearchPapersScreenState extends State<ResearchPapersScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _articles = [];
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
        ApiService.get('/research/articles/'),
        ApiService.get('/research/categories/'),
      ]);
      final raw0 = (results[0].data as Map?)?['data'] ?? results[0].data;
      final raw1 = (results[1].data as Map?)?['data'] ?? results[1].data;
      setState(() {
        _articles = _extractList(raw0).cast<Map<String, dynamic>>();
        _categories = _extractList(raw1).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filtered {
    var list = _articles;
    if (_selectedCategoryId != null) {
      list = list.where((a) => a['category'] == _selectedCategoryId).toList();
    }
    if (_search.trim().isNotEmpty) {
      final q = _search.toLowerCase();
      list = list.where((a) =>
        a['title']?.toString().toLowerCase().contains(q) == true ||
        a['summary']?.toString().toLowerCase().contains(q) == true,
      ).toList();
    }
    return list;
  }

  String _fmtDate(dynamic dt) {
    if (dt == null) return '';
    try {
      final p = DateTime.parse(dt.toString());
      return '${p.day} ${_month(p.month)} ${p.year}';
    } catch (_) {
      return dt.toString().substring(0, 10);
    }
  }

  String _month(int m) =>
      ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1];

  void _openArticle(Map<String, dynamic> article) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ArticleDetailSheet(article: article),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Research Papers',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push('/research/new-paper');
          _load();
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Article'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Search bar
                  TextField(
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search articles...',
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
                  // Category filter chips
                  if (_categories.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _CategoryChip(
                            label: 'All',
                            selected: _selectedCategoryId == null,
                            color: AppColors.primary,
                            onTap: () => setState(() => _selectedCategoryId = null),
                          ),
                          ..._categories.map((cat) {
                            final colorHex = cat['color']?.toString() ?? '#4CAF50';
                            Color color;
                            try {
                              color = Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
                            } catch (_) {
                              color = AppColors.primary;
                            }
                            return _CategoryChip(
                              label: cat['name']?.toString() ?? '',
                              selected: _selectedCategoryId == cat['id'],
                              color: color,
                              onTap: () => setState(() =>
                                _selectedCategoryId = _selectedCategoryId == cat['id'] ? null : cat['id'] as int?),
                            );
                          }),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (_filtered.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text('No articles found', style: TextStyle(color: Colors.black38, fontSize: 15)),
                      ),
                    )
                  else
                    ..._filtered.map((article) => GestureDetector(
                      onTap: () => _openArticle(article),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (article['category_name'] != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(article['category_name'].toString(),
                                          style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w600)),
                                    ),
                                  if (article['is_verified'] == true) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.verified, size: 14, color: Color(0xFF2196F3)),
                                  ],
                                  const Spacer(),
                                  if (article['read_time_minutes'] != null)
                                    Text('${article['read_time_minutes']} min read',
                                        style: const TextStyle(fontSize: 11, color: Colors.black38)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                article['title']?.toString() ?? '',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.black87),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (article['summary'] != null && article['summary'].toString().isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  article['summary'].toString(),
                                  style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.4),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(Icons.person_outline, size: 13, color: Colors.black38),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      article['author_name']?.toString() ?? 'Author',
                                      style: const TextStyle(fontSize: 11, color: Colors.black45),
                                    ),
                                  ),
                                  if (article['view_count'] != null)
                                    Row(children: [
                                      const Icon(Icons.visibility_outlined, size: 12, color: Colors.black38),
                                      const SizedBox(width: 3),
                                      Text('${article['view_count']}', style: const TextStyle(fontSize: 11, color: Colors.black38)),
                                    ]),
                                  const SizedBox(width: 8),
                                  Text(_fmtDate(article['published_at'] ?? article['created_at']),
                                      style: const TextStyle(fontSize: 11, color: Colors.black38)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )),
                  const SizedBox(height: 80),
                ],
              ),
            ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _CategoryChip({required this.label, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : Colors.grey.shade200),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.black54,
          ),
        ),
      ),
    );
  }
}

class _ArticleDetailSheet extends StatelessWidget {
  final Map<String, dynamic> article;
  const _ArticleDetailSheet({required this.article});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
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
                  if (article['category_name'] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(article['category_name'].toString(),
                          style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    article['title']?.toString() ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.person_outline, size: 14, color: Colors.black38),
                    const SizedBox(width: 4),
                    Text(article['author_name']?.toString() ?? 'Author',
                        style: const TextStyle(fontSize: 12, color: Colors.black45)),
                    const Spacer(),
                    if (article['read_time_minutes'] != null)
                      Text('${article['read_time_minutes']} min read',
                          style: const TextStyle(fontSize: 12, color: Colors.black38)),
                  ]),
                  const Divider(height: 24),
                  if (article['summary'] != null && article['summary'].toString().isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
                      ),
                      child: Text(article['summary'].toString(),
                          style: const TextStyle(fontSize: 14, color: Colors.black54, fontStyle: FontStyle.italic, height: 1.5)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (article['body'] != null)
                    Text(article['body'].toString(),
                        style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.6)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
