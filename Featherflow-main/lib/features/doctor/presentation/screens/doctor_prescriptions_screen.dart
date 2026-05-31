import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DoctorPrescriptionsScreen extends StatefulWidget {
  const DoctorPrescriptionsScreen({super.key});

  @override
  State<DoctorPrescriptionsScreen> createState() =>
      _DoctorPrescriptionsScreenState();
}

class _DoctorPrescriptionsScreenState extends State<DoctorPrescriptionsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _prescriptions = [];
  List<Map<String, dynamic>> _consultations = [];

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
        ApiService.get('/consultation/prescriptions/'),
        ApiService.get('/consultation/appointments/?status=Confirmed'),
      ]);
      final raw0 = (results[0].data as Map?)?['data'] ?? results[0].data;
      final raw1 = (results[1].data as Map?)?['data'] ?? results[1].data;
      setState(() {
        _prescriptions = _extractList(raw0).cast<Map<String, dynamic>>();
        _consultations = _extractList(raw1).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _showNewSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _NewPrescriptionSheet(
        consultations: _consultations,
        onSaved: () {
          Navigator.pop(ctx);
          _load();
        },
      ),
    );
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
        title: const Text('Prescriptions',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700, fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showNewSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Prescription'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _prescriptions.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.medication_outlined, size: 48, color: Colors.black26),
                      SizedBox(height: 12),
                      Text('No prescriptions yet', style: TextStyle(color: Colors.black38, fontSize: 15)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _prescriptions.length,
                    itemBuilder: (_, i) {
                      final p = _prescriptions[i];
                      final items = (p['items'] as List?) ?? [];
                      return Container(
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
                                  const Icon(Icons.medical_services_outlined, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      p['farmer_name']?.toString() ?? 'Patient #${p['farmer']}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                    ),
                                  ),
                                  Text(_fmtDate(p['created_at']),
                                      style: const TextStyle(fontSize: 11, color: Colors.black45)),
                                ],
                              ),
                              if (items.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                const Text('Medicines', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black45)),
                                const SizedBox(height: 4),
                                ...items.take(3).map((item) {
                                  final m = item as Map;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.circle, size: 6, color: AppColors.primary),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '${m['medicine_name'] ?? m['medicine']} — ${m['dosage'] ?? ''} (${m['frequency'] ?? ''})',
                                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                if (items.length > 3)
                                  Text('+ ${items.length - 3} more',
                                      style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                              ],
                              if (p['notes'] != null) ...[
                                const SizedBox(height: 8),
                                Text(p['notes'].toString(),
                                    style: const TextStyle(fontSize: 12, color: Colors.black45),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _NewPrescriptionSheet extends StatefulWidget {
  final List<Map<String, dynamic>> consultations;
  final VoidCallback onSaved;
  const _NewPrescriptionSheet({required this.consultations, required this.onSaved});

  @override
  State<_NewPrescriptionSheet> createState() => _NewPrescriptionSheetState();
}

class _NewPrescriptionSheetState extends State<_NewPrescriptionSheet> {
  final _form = GlobalKey<FormState>();
  final _notesCtrl = TextEditingController();
  int? _consultationId;
  bool _saving = false;

  // Medicine items
  final List<_MedItem> _items = [_MedItem()];

  @override
  void dispose() {
    _notesCtrl.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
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
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final items = _items.map((item) => {
        'medicine': item.medicineCtrl.text.trim(),
        'dosage': item.dosageCtrl.text.trim(),
        'frequency': item.frequencyCtrl.text.trim(),
        'duration': item.durationCtrl.text.trim(),
      }).toList();

      await ApiService.post('/consultation/prescriptions/', data: {
        if (_consultationId != null) 'consultation': _consultationId,
        'items': items,
        'notes': _notesCtrl.text.trim(),
      });
      widget.onSaved();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.response?.data?['message'] ?? 'Failed to save'),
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
              Center(
                child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2))),
              ),
              const Text('New Prescription', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (widget.consultations.isNotEmpty) ...[
                const Text('Consultation', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  value: _consultationId,
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                  decoration: _inputDeco('Select consultation'),
                  items: widget.consultations.map((c) => DropdownMenuItem(
                    value: c['id'] as int?,
                    child: Text('${c['farmer_name'] ?? c['farmer']}', overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (v) => setState(() => _consultationId = v),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Medicines *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                  TextButton.icon(
                    onPressed: () => setState(() => _items.add(_MedItem())),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add'),
                    style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                  ),
                ],
              ),
              ..._items.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FDFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFDEEAE5)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('Medicine ${idx + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54))),
                          if (_items.length > 1)
                            GestureDetector(
                              onTap: () => setState(() {
                                _items[idx].dispose();
                                _items.removeAt(idx);
                              }),
                              child: const Icon(Icons.close, size: 16, color: Colors.red),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: item.medicineCtrl,
                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                        decoration: _inputDeco('Medicine name'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: TextFormField(
                            controller: item.dosageCtrl,
                            style: const TextStyle(color: Colors.black87, fontSize: 14),
                            decoration: _inputDeco('Dosage'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: item.frequencyCtrl,
                            style: const TextStyle(color: Colors.black87, fontSize: 14),
                            decoration: _inputDeco('Frequency'),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: item.durationCtrl,
                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                        decoration: _inputDeco('Duration (e.g. 7 days)'),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 4),
              const Text('Notes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _notesCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('Additional instructions'),
                maxLines: 2,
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
                      : const Text('Save Prescription', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedItem {
  final medicineCtrl = TextEditingController();
  final dosageCtrl = TextEditingController();
  final frequencyCtrl = TextEditingController();
  final durationCtrl = TextEditingController();

  void dispose() {
    medicineCtrl.dispose();
    dosageCtrl.dispose();
    frequencyCtrl.dispose();
    durationCtrl.dispose();
  }
}
