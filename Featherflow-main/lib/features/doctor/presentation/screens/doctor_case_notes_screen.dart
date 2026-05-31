import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class DoctorCaseNotesScreen extends StatefulWidget {
  const DoctorCaseNotesScreen({super.key});

  @override
  State<DoctorCaseNotesScreen> createState() => _DoctorCaseNotesScreenState();
}

class _DoctorCaseNotesScreenState extends State<DoctorCaseNotesScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _notes = [];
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
        ApiService.get('/consultation/case-notes/'),
        ApiService.get('/consultation/appointments/?status=Confirmed'),
      ]);
      final raw0 = (results[0].data as Map?)?['data'] ?? results[0].data;
      final raw1 = (results[1].data as Map?)?['data'] ?? results[1].data;
      setState(() {
        _notes = _extractList(raw0).cast<Map<String, dynamic>>();
        _consultations = _extractList(raw1).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddNoteSheet(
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
        title: const Text('Case Notes',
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
        label: const Text('Add Note'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notes.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.note_outlined, size: 48, color: Colors.black26),
                      SizedBox(height: 12),
                      Text('No case notes yet', style: TextStyle(color: Colors.black38, fontSize: 15)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notes.length,
                    itemBuilder: (_, i) {
                      final n = _notes[i];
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
                                  const Icon(Icons.event_note_outlined, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Consultation #${n['consultation'] ?? ''}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                    ),
                                  ),
                                  Text(_fmtDate(n['created_at']),
                                      style: const TextStyle(fontSize: 11, color: Colors.black45)),
                                ],
                              ),
                              if (n['diagnosis'] != null) ...[
                                const SizedBox(height: 8),
                                const Text('Diagnosis', style: TextStyle(fontSize: 12, color: Colors.black45, fontWeight: FontWeight.w600)),
                                Text(n['diagnosis'].toString(), style: const TextStyle(fontSize: 13, color: Colors.black87)),
                              ],
                              if (n['content'] != null) ...[
                                const SizedBox(height: 8),
                                const Text('Notes', style: TextStyle(fontSize: 12, color: Colors.black45, fontWeight: FontWeight.w600)),
                                Text(n['content'].toString(), style: const TextStyle(fontSize: 13, color: Colors.black54)),
                              ],
                              if (n['treatment_plan'] != null) ...[
                                const SizedBox(height: 8),
                                const Text('Treatment Plan', style: TextStyle(fontSize: 12, color: Colors.black45, fontWeight: FontWeight.w600)),
                                Text(n['treatment_plan'].toString(), style: const TextStyle(fontSize: 13, color: Colors.black54)),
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

class _AddNoteSheet extends StatefulWidget {
  final List<Map<String, dynamic>> consultations;
  final VoidCallback onSaved;
  const _AddNoteSheet({required this.consultations, required this.onSaved});

  @override
  State<_AddNoteSheet> createState() => _AddNoteSheetState();
}

class _AddNoteSheetState extends State<_AddNoteSheet> {
  final _form = GlobalKey<FormState>();
  final _contentCtrl = TextEditingController();
  final _diagnosisCtrl = TextEditingController();
  final _treatmentCtrl = TextEditingController();
  int? _consultationId;
  bool _saving = false;

  @override
  void dispose() {
    _contentCtrl.dispose();
    _diagnosisCtrl.dispose();
    _treatmentCtrl.dispose();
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
      await ApiService.post('/consultation/case-notes/', data: {
        if (_consultationId != null) 'consultation': _consultationId,
        'content': _contentCtrl.text.trim(),
        'diagnosis': _diagnosisCtrl.text.trim(),
        'treatment_plan': _treatmentCtrl.text.trim(),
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
              const Text('Add Case Note', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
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
                    child: Text('${c['farmer_name'] ?? c['farmer']} — ${c['scheduled_date'] ?? ''}', overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (v) => setState(() => _consultationId = v),
                ),
                const SizedBox(height: 12),
              ],
              const Text('Diagnosis *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _diagnosisCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('e.g. Newcastle disease'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              const Text('Notes / Content *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _contentCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('Clinical observations and notes'),
                maxLines: 3,
                validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              const Text('Treatment Plan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _treatmentCtrl,
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                decoration: _inputDeco('Recommended treatment'),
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
                      : const Text('Save Note', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
