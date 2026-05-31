import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class NewPaperScreen extends StatefulWidget {
  const NewPaperScreen({super.key});

  @override
  State<NewPaperScreen> createState() => _NewPaperScreenState();
}

class _NewPaperScreenState extends State<NewPaperScreen> {
  final _form = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  final _readTimeCtrl = TextEditingController(text: '5');

  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  bool _saving = false;
  bool _loadingCats = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    _bodyCtrl.dispose();
    _tagsCtrl.dispose();
    _readTimeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final res = await ApiService.get('/research/categories/');
      final raw = (res.data as Map?)?['data'] ?? res.data;
      List<dynamic> list = [];
      if (raw is Map && raw['results'] != null) list = raw['results'] as List;
      else if (raw is List) list = raw;
      setState(() {
        _categories = list.cast<Map<String, dynamic>>();
        _loadingCats = false;
      });
    } catch (_) {
      setState(() => _loadingCats = false);
    }
  }

  InputDecoration _deco(String hint, {String? label}) => InputDecoration(
    hintText: hint,
    labelText: label,
    hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
    labelStyle: const TextStyle(color: Colors.black54, fontSize: 13),
    filled: true,
    fillColor: const Color(0xFFF8FDFB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.red)),
    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
  );

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    // Parse tags from comma-separated string
    final tags = _tagsCtrl.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    setState(() => _saving = true);
    try {
      await ApiService.post('/research/articles/', data: {
        'title': _titleCtrl.text.trim(),
        'summary': _summaryCtrl.text.trim(),
        'body': _bodyCtrl.text.trim(),
        if (_categoryId != null) 'category': _categoryId,
        'tags': tags,
        'read_time_minutes': int.tryParse(_readTimeCtrl.text.trim()) ?? 5,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article published successfully!'), backgroundColor: AppColors.primary),
        );
        context.pop();
      }
    } on DioException catch (e) {
      if (mounted) {
        final msg = e.response?.data?['message'] ??
            e.response?.data?.toString() ??
            'Failed to publish article';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('New Article',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                  : const Text('Publish', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Title
            const _Label('Title *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.black87, fontSize: 15, fontWeight: FontWeight.w600),
              decoration: _deco('e.g. Newcastle Disease Management in Poultry Farms'),
              maxLines: 2,
              validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
            ),
            const SizedBox(height: 14),

            // Category
            const _Label('Category'),
            const SizedBox(height: 6),
            _loadingCats
                ? const LinearProgressIndicator()
                : DropdownButtonFormField<int>(
                    value: _categoryId,
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                    decoration: _deco('Select a category (optional)'),
                    items: _categories.map((c) => DropdownMenuItem(
                      value: c['id'] as int?,
                      child: Text(c['name']?.toString() ?? ''),
                    )).toList(),
                    onChanged: (v) => setState(() => _categoryId = v),
                  ),
            const SizedBox(height: 14),

            // Summary
            const _Label('Summary'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _summaryCtrl,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
              decoration: _deco('Brief overview of the article (shown in listings)'),
              maxLines: 3,
            ),
            const SizedBox(height: 14),

            // Body
            const _Label('Full Article Content *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _bodyCtrl,
              style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.5),
              decoration: _deco('Write the full article here...'),
              maxLines: 12,
              validator: (v) => v == null || v.trim().isEmpty ? 'Article content is required' : null,
            ),
            const SizedBox(height: 14),

            // Tags + Read time in a row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('Tags'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _tagsCtrl,
                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                        decoration: _deco('disease, vaccine, poultry'),
                      ),
                      const SizedBox(height: 4),
                      const Text('Separate with commas', style: TextStyle(fontSize: 11, color: Colors.black38)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('Read Time (min)'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _readTimeCtrl,
                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                        decoration: _deco('5'),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v != null && v.trim().isNotEmpty && int.tryParse(v.trim()) == null) {
                            return 'Must be a number';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Publish button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.publish_outlined),
                label: Text(_saving ? 'Publishing...' : 'Publish Article'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87));
  }
}
