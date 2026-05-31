import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class PharmacyInventoryScreen extends StatefulWidget {
  const PharmacyInventoryScreen({super.key});

  @override
  State<PharmacyInventoryScreen> createState() =>
      _PharmacyInventoryScreenState();
}

class _PharmacyInventoryScreenState extends State<PharmacyInventoryScreen> {
  bool _loading = true;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _inventory = [];
  List<Map<String, dynamic>> _medicines = [];
  String _filter = 'All';

  static const _statuses = ['All', 'InStock', 'LowStock', 'OutOfStock'];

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
      try {
        final sumRes = await ApiService.get('/pharmacy/inventory/summary/');
        final raw = (sumRes.data as Map?)?['data'] ?? sumRes.data;
        _summary = (raw as Map?)?.cast<String, dynamic>() ?? {};
      } catch (_) {}

      final results = await Future.wait([
        ApiService.get('/pharmacy/inventory/'),
        ApiService.get('/pharmacy/medicines/'),
      ]);
      final raw0 = (results[0].data as Map?)?['data'] ?? results[0].data;
      final raw1 = (results[1].data as Map?)?['data'] ?? results[1].data;
      setState(() {
        _inventory = _extractList(raw0).cast<Map<String, dynamic>>();
        _medicines = _extractList(raw1).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filtered => _filter == 'All'
      ? _inventory
      : _inventory.where((i) => i['status'] == _filter).toList();

  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddStockSheet(
        medicines: _medicines,
        onSaved: () {
          Navigator.pop(ctx);
          _load();
        },
      ),
    );
  }

  void _showUpdateSheet(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _UpdateStockSheet(
        item: item,
        onSaved: () {
          Navigator.pop(ctx);
          _load();
        },
      ),
    );
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'InStock': return AppColors.primary;
      case 'LowStock': return Colors.orange;
      case 'OutOfStock': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'InStock': return 'In Stock';
      case 'LowStock': return 'Low Stock';
      case 'OutOfStock': return 'Out of Stock';
      default: return s;
    }
  }

  String _fmtDate(dynamic dt) {
    if (dt == null) return '';
    try {
      final p = DateTime.parse(dt.toString());
      return '${p.year}-${p.month.toString().padLeft(2, '0')}-${p.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return dt.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Inventory',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Stock'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Summary cards
                  Row(children: [
                    _StatCard(
                      label: 'In Stock',
                      value: (_summary['inStockCount'] ?? 0).toString(),
                      color: AppColors.primary,
                      icon: Icons.check_circle_outline,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Low Stock',
                      value: (_summary['lowStockCount'] ?? 0).toString(),
                      color: Colors.orange,
                      icon: Icons.warning_amber_outlined,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Out of Stock',
                      value: (_summary['outOfStockCount'] ?? 0).toString(),
                      color: Colors.red,
                      icon: Icons.remove_circle_outline,
                    ),
                  ]),
                  const SizedBox(height: 16),
                  // Filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _statuses.map((s) {
                        final active = _filter == s;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(s == 'All' ? 'All' : _statusLabel(s)),
                            selected: active,
                            onSelected: (_) => setState(() => _filter = s),
                            selectedColor: AppColors.primary.withOpacity(0.15),
                            checkmarkColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: active ? AppColors.primary : Colors.black54,
                              fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_filtered.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text('No inventory items', style: TextStyle(color: Colors.black38, fontSize: 15)),
                      ),
                    )
                  else
                    ..._filtered.map((item) {
                      final status = item['status']?.toString() ?? 'InStock';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                          border: Border(left: BorderSide(color: _statusColor(status), width: 3)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['medicine_name']?.toString() ?? item['medicine']?.toString() ?? 'Medicine',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(children: [
                                      _Tag('Qty: ${item['quantity'] ?? 0}', Colors.black54),
                                      const SizedBox(width: 8),
                                      _Tag('৳${item['unit_price'] ?? 0}', AppColors.primary),
                                    ]),
                                    if (item['expiry_date'] != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text('Exp: ${_fmtDate(item['expiry_date'])}',
                                            style: const TextStyle(fontSize: 11, color: Colors.black38)),
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: _statusColor(status).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(_statusLabel(status),
                                        style: TextStyle(color: _statusColor(status), fontSize: 11, fontWeight: FontWeight.w600)),
                                  ),
                                  const SizedBox(height: 8),
                                  GestureDetector(
                                    onTap: () => _showUpdateSheet(item),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text('Update', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 80),
                ],
              ),
            ),
    );
  }
}

// ── Stat Card ──────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _StatCard({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.black45), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500));
  }
}

// ── Add Stock Sheet ────────────────────────────────────────────────────────
class _AddStockSheet extends StatefulWidget {
  final List<Map<String, dynamic>> medicines;
  final VoidCallback onSaved;
  const _AddStockSheet({required this.medicines, required this.onSaved});

  @override
  State<_AddStockSheet> createState() => _AddStockSheetState();
}

class _AddStockSheetState extends State<_AddStockSheet> {
  final _form = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _batchCtrl = TextEditingController();
  int? _medicineId;
  DateTime? _expiry;
  bool _saving = false;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _batchCtrl.dispose();
    super.dispose();
  }

  InputDecoration _deco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
    filled: true,
    fillColor: const Color(0xFFF8FDFB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.primary)),
  );

  Future<void> _pickExpiry() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 180)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (d != null) setState(() => _expiry = d);
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_medicineId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a medicine'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiService.post('/pharmacy/inventory/', data: {
        'medicine': _medicineId,
        'quantity': int.parse(_qtyCtrl.text.trim()),
        'unit_price': _priceCtrl.text.trim(),
        if (_expiry != null) 'expiry_date': _fmtDate(_expiry!),
        if (_batchCtrl.text.trim().isNotEmpty) 'batch_number': _batchCtrl.text.trim(),
      });
      widget.onSaved();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to add stock'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)))),
              const Text('Add Stock', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              const Text('Medicine *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                value: _medicineId,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _deco('Select medicine'),
                items: widget.medicines.map((m) => DropdownMenuItem(
                  value: m['id'] as int?,
                  child: Text(m['name']?.toString() ?? '', overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (v) => setState(() => _medicineId = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Quantity *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _qtyCtrl,
                      style: const TextStyle(color: Colors.black87, fontSize: 14),
                      decoration: _deco('e.g. 100'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        if (int.tryParse(v.trim()) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Unit Price (৳) *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _priceCtrl,
                      style: const TextStyle(color: Colors.black87, fontSize: 14),
                      decoration: _deco('e.g. 50.00'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        if (double.tryParse(v.trim()) == null) return 'Invalid';
                        return null;
                      },
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              const Text('Batch Number', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _batchCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _deco('Optional batch number'),
              ),
              const SizedBox(height: 12),
              const Text('Expiry Date', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _pickExpiry,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFDEEAE5)),
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xFFF8FDFB),
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      _expiry != null ? _fmtDate(_expiry!) : 'Select expiry date',
                      style: TextStyle(fontSize: 14, color: _expiry != null ? Colors.black87 : Colors.black38),
                    ),
                  ]),
                ),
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
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Add Stock', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Update Stock Sheet ─────────────────────────────────────────────────────
class _UpdateStockSheet extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback onSaved;
  const _UpdateStockSheet({required this.item, required this.onSaved});

  @override
  State<_UpdateStockSheet> createState() => _UpdateStockSheetState();
}

class _UpdateStockSheetState extends State<_UpdateStockSheet> {
  late final TextEditingController _qtyCtrl;
  String _status = 'InStock';
  bool _saving = false;

  static const _statuses = ['InStock', 'LowStock', 'OutOfStock'];

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: widget.item['quantity']?.toString() ?? '');
    _status = widget.item['status']?.toString() ?? 'InStock';
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  InputDecoration _deco(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
    filled: true,
    fillColor: const Color(0xFFF8FDFB),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDEEAE5))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.primary)),
  );

  Future<void> _submit() async {
    final qty = int.tryParse(_qtyCtrl.text.trim());
    if (qty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid quantity'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final id = widget.item['id'];
      await ApiService.patch('/pharmacy/inventory/$id/', data: {
        'quantity': qty,
        'status': _status,
      });
      widget.onSaved();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to update'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final medName = widget.item['medicine_name']?.toString() ?? widget.item['medicine']?.toString() ?? 'Medicine';
    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)))),
            Text('Update: $medName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            const Text('Quantity', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _qtyCtrl,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
              decoration: _deco('Enter quantity'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            const Text('Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _status,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
              decoration: _deco('Select status'),
              items: _statuses.map((s) {
                final label = s == 'InStock' ? 'In Stock' : s == 'LowStock' ? 'Low Stock' : 'Out of Stock';
                return DropdownMenuItem(value: s, child: Text(label));
              }).toList(),
              onChanged: (v) => setState(() => _status = v ?? _status),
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
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
