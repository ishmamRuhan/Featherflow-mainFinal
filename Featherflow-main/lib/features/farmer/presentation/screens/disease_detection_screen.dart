import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';
import 'package:featherflow/core/l10n/app_localizations.dart';

class DiseaseDetectionScreen extends StatefulWidget {
  const DiseaseDetectionScreen({super.key});

  @override
  State<DiseaseDetectionScreen> createState() =>
      _DiseaseDetectionScreenState();
}

class _DiseaseDetectionScreenState extends State<DiseaseDetectionScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _scans = [];
  List<Map<String, dynamic>> _farms = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.get('/disease/scans/'),
        ApiService.get('/farm/farms/'),
      ]);

      List<Map<String, dynamic>> scans = [];
      final scanData = (results[0].data as Map?)?['data'];
      if (scanData is Map) {
        scans = List<Map<String, dynamic>>.from(
            scanData['results'] as List? ?? []);
      } else if (scanData is List) {
        scans = List<Map<String, dynamic>>.from(scanData);
      }

      List<Map<String, dynamic>> farms = [];
      final farmRaw = results[1].data as Map?;
      final farmData = farmRaw?['data'] ?? farmRaw;
      if (farmData is Map) {
        farms = List<Map<String, dynamic>>.from(
            farmData['results'] as List? ?? []);
      } else if (farmData is List) {
        farms = List<Map<String, dynamic>>.from(farmData);
      }

      if (mounted) {
        setState(() {
          _scans = scans;
          _farms = farms;
          _isLoading = false;
        });
      }
    } on DioException {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadScans() async => _loadData();

  Future<void> _showUploadSheet() async {
    if (_farms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create a farm first.')),
      );
      return;
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _UploadScanSheet(
        farms: _farms,
        onSaved: () {
          Navigator.pop(ctx);
          _loadScans();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    // Latest scan with a result (status != pending)
    final latestScan = _scans.isNotEmpty ? _scans[0] : null;
    final hasResult = latestScan != null &&
        latestScan['result'] != null &&
        (latestScan['status']?.toString() ?? '') != 'pending';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          l.diseaseDetection,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: AppSpacing.sm),
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.18),
              borderRadius: AppRadius.fullAll,
              border: Border.all(color: AppColors.secondary),
            ),
            child: Text(
              l.freeScansBadge,
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.home, color: Colors.white),
            onPressed: () => context.go('/farmer'),
            tooltip: 'Home',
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
                  _UploadSection(onUpload: _showUploadSheet),
                  const SizedBox(height: AppSpacing.md),
                  if (hasResult) ...[
                    _ResultCard(
                      scan: latestScan!,
                      onAskChatbot: () => ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(
                              content: Text('AI Chatbot coming soon!'))),
                      onBookVet: () => context.go('/farmer/vet-map'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _RecentCasesSection(scans: _scans),
                  const SizedBox(height: AppSpacing.md),
                  const _PaywallBanner(),
                  const SizedBox(height: AppSpacing.md),
                  _FindVetButton(
                      onTap: () => context.go('/farmer/vet-map')),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
    );
  }
}

// ── Upload Section ────────────────────────────────────────────────────────────

class _UploadSection extends StatelessWidget {
  final VoidCallback onUpload;

  const _UploadSection({required this.onUpload});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.uploadImage,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87),
        ),
        const SizedBox(height: AppSpacing.md),
        GestureDetector(
          onTap: onUpload,
          child: CustomPaint(
            painter: _DashedBorderPainter(),
            child: Container(
              width: double.infinity,
              height: 180,
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: onUpload,
                        icon: const Icon(Icons.camera_alt_outlined,
                            color: AppColors.primary, size: 28),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      IconButton(
                        onPressed: onUpload,
                        icon: const Icon(Icons.photo_library_outlined,
                            color: AppColors.primary, size: 28),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l.dropChickenImage,
                    style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ElevatedButton(
                    onPressed: onUpload,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm),
                      shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.smAll),
                      textStyle: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    child: Text(l.chooseFile),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            const Icon(Icons.info_outline,
                size: 14, color: Colors.orange),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                l.clearImagesHint,
                style: const TextStyle(
                    fontSize: 12,
                    color: Colors.orange,
                    fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashWidth = 8.0;
    const dashSpace = 5.0;
    const radius = Radius.circular(AppRadius.lg);

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        radius,
      ));

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(
            metric.extractPath(distance, distance + dashWidth), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Result Card ───────────────────────────────────────────────────────────────

class _ResultCard extends StatelessWidget {
  final Map<String, dynamic> scan;
  final VoidCallback onAskChatbot;
  final VoidCallback onBookVet;

  const _ResultCard({
    required this.scan,
    required this.onAskChatbot,
    required this.onBookVet,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final result = scan['result'] as Map<String, dynamic>?;
    final diseaseName = result?['disease_name']?.toString() ?? 'Unknown';
    final confidenceScore =
        (result?['confidence_score'] as num?)?.toDouble() ?? 0.0;
    final confidencePct =
        '${(confidenceScore * 100).toStringAsFixed(0)}%';
    final recommendation =
        result?['recommendation']?.toString() ?? '';

    // Derive severity: high if confidence > 0.8, medium otherwise
    final String severityLabel;
    final Color severityColor;
    if (confidenceScore >= 0.8) {
      severityLabel = l.severityHigh;
      severityColor = AppColors.error;
    } else if (confidenceScore >= 0.5) {
      severityLabel = 'Medium';
      severityColor = Colors.orange;
    } else {
      severityLabel = 'Low';
      severityColor = AppColors.secondary;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: const Color(0xFFDEEAE5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.detectionResult,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      diseaseName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: severityColor.withValues(alpha: 0.1),
                  borderRadius: AppRadius.smAll,
                  border: Border.all(color: severityColor),
                ),
                child: Text(
                  severityLabel,
                  style: TextStyle(
                    color: severityColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Text(l.confidence,
                  style: const TextStyle(
                      fontSize: 13, color: Colors.black54)),
              Text(
                confidencePct,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.smAll,
                  child: LinearProgressIndicator(
                    value: confidenceScore,
                    backgroundColor: const Color(0xFFE0E8E4),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.secondary),
                    minHeight: 8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(color: Color(0xFFE0E8E4)),
          const SizedBox(height: AppSpacing.sm),
          if (recommendation.isNotEmpty) ...[
            _ActionList(
              title: l.whatToDo,
              titleColor: AppColors.secondary,
              icon: Icons.check_circle_outline,
              iconColor: AppColors.secondary,
              items: recommendation
                  .split('\n')
                  .where((s) => s.trim().isNotEmpty)
                  .take(3)
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else ...[
            _ActionList(
              title: l.whatToDo,
              titleColor: AppColors.secondary,
              icon: Icons.check_circle_outline,
              iconColor: AppColors.secondary,
              items: [
                l.actionIsolate,
                l.actionHydration,
                l.actionTemperature,
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _ActionList(
              title: l.doNotDo,
              titleColor: AppColors.error,
              icon: Icons.cancel_outlined,
              iconColor: AppColors.error,
              items: [l.actionNoSelfMed],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAskChatbot,
                  icon: const Icon(Icons.smart_toy_outlined, size: 16),
                  label: Text(l.askChatbot),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.smAll),
                    textStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onBookVet,
                  icon: const Icon(Icons.medical_services_outlined,
                      size: 16),
                  label: Text(l.bookVet),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.smAll),
                    textStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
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

class _ActionList extends StatelessWidget {
  final String title;
  final Color titleColor;
  final IconData icon;
  final Color iconColor;
  final List<String> items;

  const _ActionList({
    required this.title,
    required this.titleColor,
    required this.icon,
    required this.iconColor,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: titleColor),
        ),
        const SizedBox(height: AppSpacing.xs),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 15, color: iconColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                          fontSize: 13, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

// ── Recent Cases ──────────────────────────────────────────────────────────────

enum _CaseStatus { detected, suspected, clear }

class _RecentCasesSection extends StatelessWidget {
  final List<Map<String, dynamic>> scans;

  const _RecentCasesSection({required this.scans});

  _CaseStatus _parseStatus(Map<String, dynamic> scan) {
    final status = scan['status']?.toString().toLowerCase() ?? '';
    final result = scan['result'] as Map<String, dynamic>?;
    if (result == null) return _CaseStatus.suspected;
    final diseaseName =
        result['disease_name']?.toString().toLowerCase() ?? '';
    if (diseaseName.contains('healthy') || diseaseName == 'normal') {
      return _CaseStatus.clear;
    }
    final confidence =
        (result['confidence_score'] as num?)?.toDouble() ?? 0.0;
    return confidence >= 0.8
        ? _CaseStatus.detected
        : _CaseStatus.suspected;
  }

  String _fmtDate(String? raw) {
    if (raw == null || raw.isEmpty) return '--';
    try {
      final d = DateTime.parse(raw);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.recentCases,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black87),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: const Color(0xFFDEEAE5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: scans.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Text('No scan history',
                      style: TextStyle(color: Colors.black54)),
                )
              : Column(
                  children: [
                    _CaseTableHeader(l: l),
                    const Divider(height: 1, color: Color(0xFFDEEAE5)),
                    ...List.generate(
                      scans.length,
                      (i) {
                        final scan = scans[i];
                        final result =
                            scan['result'] as Map<String, dynamic>?;
                        final caseName = result?['disease_name']
                                ?.toString() ??
                            'Pending';
                        final confidence =
                            (result?['confidence_score'] as num?)
                                    ?.toDouble() ??
                                0.0;
                        final confidencePct =
                            '${(confidence * 100).toStringAsFixed(0)}%';
                        final statusType = _parseStatus(scan);
                        final date =
                            _fmtDate(scan['scan_date']?.toString() ??
                                scan['created_at']?.toString());

                        return Column(
                          children: [
                            _CaseTableRow(
                              l: l,
                              date: date,
                              caseName: caseName,
                              confidence: confidence > 0
                                  ? confidencePct
                                  : '--',
                              statusType: statusType,
                              scanId: scan['id'] as int?,
                            ),
                            if (i < scans.length - 1)
                              const Divider(
                                  height: 1,
                                  color: Color(0xFFDEEAE5)),
                          ],
                        );
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CaseTableHeader extends StatelessWidget {
  final AppLocalizations l;

  const _CaseTableHeader({required this.l});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        color: Color(0xFFF0F7F4),
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: _HeaderCell(l.caseDate)),
          Expanded(flex: 3, child: _HeaderCell(l.caseCase)),
          Expanded(flex: 2, child: _HeaderCell(l.caseConfidence)),
          Expanded(flex: 2, child: _HeaderCell(l.caseStatus)),
          Expanded(flex: 2, child: _HeaderCell(l.caseAction)),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.primary),
    );
  }
}

class _CaseTableRow extends StatelessWidget {
  final AppLocalizations l;
  final String date;
  final String caseName;
  final String confidence;
  final _CaseStatus statusType;
  final int? scanId;

  const _CaseTableRow({
    required this.l,
    required this.date,
    required this.caseName,
    required this.confidence,
    required this.statusType,
    this.scanId,
  });

  Color get _statusColor {
    switch (statusType) {
      case _CaseStatus.detected:
        return AppColors.error;
      case _CaseStatus.suspected:
        return Colors.orange;
      case _CaseStatus.clear:
        return AppColors.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor;

    String statusLabel;
    switch (statusType) {
      case _CaseStatus.detected:
        statusLabel = l.statusDetected;
      case _CaseStatus.suspected:
        statusLabel = l.statusSuspected;
      case _CaseStatus.clear:
        statusLabel = l.statusClear;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(date,
                style:
                    const TextStyle(fontSize: 10, color: Colors.grey)),
          ),
          Expanded(
            flex: 3,
            child: Text(
              caseName,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              confidence,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: scanId == null
                  ? null
                  : () => showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        builder: (_) =>
                            _ScanStatusSheet(scanId: scanId!),
                      ),
              child: Text(
                l.caseView,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Paywall Banner ────────────────────────────────────────────────────────────

class _PaywallBanner extends StatelessWidget {
  const _PaywallBanner();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, color: Colors.white, size: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.freeScansUsedUp,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700),
                ),
                Text(
                  l.upgradeToContinue,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ElevatedButton(
            onPressed: () => context.go('/subscription'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm),
              shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.smAll),
              textStyle: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700),
            ),
            child: Text(l.viewPlans),
          ),
        ],
      ),
    );
  }
}

// ── Find Vet Button ───────────────────────────────────────────────────────────

class _FindVetButton extends StatelessWidget {
  final VoidCallback onTap;
  const _FindVetButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.location_on_outlined, size: 20),
        label: Text(l.findVetNearby),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding:
              const EdgeInsets.symmetric(vertical: AppSpacing.md),
          shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll),
          textStyle: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

// ── Upload Scan Sheet ─────────────────────────────────────────────────────────

class _UploadScanSheet extends StatefulWidget {
  final List<Map<String, dynamic>> farms;
  final VoidCallback onSaved;

  const _UploadScanSheet({required this.farms, required this.onSaved});

  @override
  State<_UploadScanSheet> createState() => _UploadScanSheetState();
}

class _UploadScanSheetState extends State<_UploadScanSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  int? _selectedFarm;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.farms.isNotEmpty) {
      _selectedFarm = widget.farms[0]['id'] as int?;
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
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
      );

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    if (_selectedFarm == null) {
      setState(() => _error = 'Please select a farm.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ApiService.post('/disease/scans/', data: {
        'farm': _selectedFarm,
        'image_url': _descCtrl.text.trim().isEmpty
            ? 'scan_${DateTime.now().millisecondsSinceEpoch}.jpg'
            : _descCtrl.text.trim(),
        'status': 'pending',
      });
      widget.onSaved();
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiService.errorMessage(e);
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Submit Disease Scan',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(_error!,
                      style: TextStyle(
                          color: Colors.red.shade700, fontSize: 13)),
                ),
              const Text('Farm',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87)),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                value: _selectedFarm,
                decoration: _inputDeco('Select farm'),
                items: widget.farms.map((f) {
                  return DropdownMenuItem<int>(
                    value: f['id'] as int?,
                    child: Text(f['name']?.toString() ?? 'Farm'),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _selectedFarm = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              const Text('Image / Description',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87)),
              const SizedBox(height: 6),
              TextFormField(
                style: const TextStyle(color: Colors.black87, fontSize: 14),
                controller: _descCtrl,
                decoration: _inputDeco(
                    'Describe the symptoms or enter image filename'),
                maxLines: 3,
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
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Submit Scan',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Scan Status Sheet ─────────────────────────────────────────────────────────

class _ScanStatusSheet extends StatelessWidget {
  final int scanId;
  const _ScanStatusSheet({required this.scanId});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('scan_status')
            .doc(scanId.toString())
            .snapshots(),
        builder: (ctx, snap) {
          if (snap.hasError) {
            return const SizedBox(
              height: 120,
              child: Center(child: Text('Status unavailable', style: TextStyle(color: Colors.black54))),
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final data = snap.data?.data();
          final status = data?['status']?.toString() ?? 'unknown';
          Widget content;
          switch (status) {
            case 'queued':
              content = const _StatusContent(
                icon: Icons.hourglass_top_outlined,
                color: Colors.orange,
                title: 'Queued',
                subtitle: 'Your scan is in the queue and will be processed shortly.',
              );
            case 'processing':
              content = const _StatusContent(
                icon: Icons.autorenew,
                color: AppColors.primary,
                title: 'Processing',
                subtitle: 'AI is analyzing your scan image…',
                spinning: true,
              );
            case 'completed':
              final result = data?['result']?.toString() ?? '';
              content = _StatusContent(
                icon: Icons.check_circle_outline,
                color: Colors.green,
                title: 'Completed',
                subtitle: result.isNotEmpty ? 'Result ID: $result' : 'Analysis complete.',
              );
            default:
              content = _StatusContent(
                icon: Icons.info_outline,
                color: Colors.grey,
                title: 'Status: $status',
                subtitle: 'No additional information available.',
              );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Scan Status',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              content,
              const SizedBox(height: 12),
            ],
          );
        },
      ),
    );
  }
}

class _StatusContent extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool spinning;

  const _StatusContent({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.spinning = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        spinning
            ? SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(strokeWidth: 3, color: color),
              )
            : Icon(icon, color: color, size: 40),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: color)),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: const TextStyle(fontSize: 13, color: Colors.black54)),
            ],
          ),
        ),
      ],
    );
  }
}
