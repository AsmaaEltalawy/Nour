import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:nour/models/client.dart';
import 'package:nour/models/visit.dart';
import 'package:nour/repositories/auth_repository.dart';
import 'package:nour/repositories/visit_repository.dart';
import 'package:nour/cubits/client_visits_cubit.dart';
import 'package:nour/widgets/nour_confirmation_dialog.dart';

part 'client_visits_models.dart';

part 'client_visit_section_screen.dart';

// Embed a Unicode font in generated PDFs. Arial on Windows supports
// Latin punctuation and Arabic characters, unlike the PDF built-in Helvetica.
Future<pw.ThemeData?> _loadNourPdfTheme() async {
  if (kIsWeb) return null;

  const regularFontPath = r'C:\Windows\Fonts\arial.ttf';
  const boldFontPath = r'C:\Windows\Fonts\arialbd.ttf';

  final regularFile = File(regularFontPath);
  final boldFile = File(boldFontPath);
  if (!await regularFile.exists() || !await boldFile.exists()) {
    // Keep PDF generation available on systems where these Windows fonts
    // are not installed. On Windows, both files should normally exist.
    return null;
  }
  final regularBytes = await regularFile.readAsBytes();
  final boldBytes = await boldFile.readAsBytes();

  final regularFont = pw.Font.ttf(ByteData.sublistView(regularBytes));

  final boldFont = pw.Font.ttf(ByteData.sublistView(boldBytes));

  return pw.ThemeData.withFont(base: regularFont, bold: boldFont);
}

Future<bool> _savePdfFile({
  required Uint8List bytes,
  required String fileName,
  required String dialogTitle,
}) async {
  final path = await FilePicker.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
    bytes: bytes,
  );
  return path != null || kIsWeb;
}

List<String> _decodeInBodyImagePaths(Map<String, String>? values) {
  if (values == null) return const [];

  final encodedPaths = values['Image Paths'];
  if (encodedPaths != null && encodedPaths.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(encodedPaths);
      if (decoded is List) {
        return decoded
            .whereType<String>()
            .where((path) => path.trim().isNotEmpty)
            .toList();
      }
    } on FormatException {
      // Fall back to the legacy single-image value.
    }
  }

  final legacyPath = values['Image Path']?.trim() ?? '';
  return legacyPath.isEmpty ? const [] : [legacyPath];
}

Future<Uint8List?> _readInBodyImageBytes(String source) async {
  if (source.startsWith('http')) {
    try {
      return await VisitRepository().downloadImage(source);
    } catch (_) {}

    if (kIsWeb) return null;
    final readablePath = await _createReadableInBodyUrl(source) ?? source;
    final request = await HttpClient().getUrl(Uri.parse(readablePath));
    final response = await request.close();
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    final bytesBuilder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      bytesBuilder.add(chunk);
    }
    return bytesBuilder.takeBytes();
  }

  if (kIsWeb) return null;
  final file = File(source);
  if (!await file.exists()) return null;
  return file.readAsBytes();
}

class ClientVisitsScreen extends StatefulWidget {
  const ClientVisitsScreen({super.key, required this.client});

  final Client client;

  @override
  State<ClientVisitsScreen> createState() => _ClientVisitsScreenState();
}

class _ClientVisitsScreenState extends State<ClientVisitsScreen> {
  late final ClientVisitsCubit _viewModel;

  // Nour palette – kept consistent with the original screen.
  static const Color teal = Color(0xFF055F67);
  static const Color sage = Color(0xFF67917D);
  static const Color cream = Color(0xFFFCFCF9);
  static const Color paleGreen = Color(0xFFE8F0E7);

  static const List<_VisitSection> _sections = [
    _VisitSection(
      keyName: 'plan',
      title: 'Plan',
      subtitle: 'Treatment plan and recommendations',
      icon: Icons.assignment_rounded,
      fields: [
        _SectionField('Day', 'Enter day'),
        _SectionField('Date', 'Enter date'),
        _SectionField('Diet Type', 'e.g. Balanced / Low carb'),
        _SectionField('Patient Name', 'Patient name'),
        _SectionField('Age', 'Enter age'),
        _SectionField('Sex', 'Enter sex'),
        _SectionField(
          'Breakfast (7–8 AM)',
          'Food items and instructions',
          maxLines: 3,
        ),
        _SectionField(
          'Morning Snacks (10–11 AM)',
          'Food items and instructions',
          maxLines: 3,
        ),
        _SectionField(
          'Lunch (1–2 PM)',
          'Food items and instructions',
          maxLines: 4,
        ),
        _SectionField(
          'Dinner (5–6 PM)',
          'Food items and instructions',
          maxLines: 4,
        ),
        _SectionField(
          'Evening Snacks (8–9 PM)',
          'Food items and instructions',
          maxLines: 3,
        ),
      ],
    ),
    _VisitSection(
      keyName: 'data',
      title: 'Data',
      subtitle: 'Client details, diagnoses, history, and observations',
      icon: Icons.bar_chart_rounded,
      fields: [
        _SectionField('Name', 'Enter client name'),
        _SectionField('Age', 'Enter age'),
        _SectionField('Sex', 'Enter sex'),
        _SectionField(
          'Diagnoses',
          'Enter diagnoses',
          maxLines: 3,
          required: false,
        ),
        _SectionField(
          'History',
          'Enter medical history',
          maxLines: 5,
          required: false,
        ),
        _SectionField(
          'Other observations',
          'Add notes or observations',
          maxLines: 4,
          required: false,
        ),
      ],
    ),
    _VisitSection(
      keyName: 'lab',
      title: 'Lab Request',
      subtitle: 'Requested laboratory tests',
      icon: Icons.science_rounded,
      fields: [
        _SectionField(
          'Requested tests',
          'List the requested tests',
          maxLines: 4,
        ),
        _SectionField(
          'Notes',
          'Add Notes for the lab',
          maxLines: 3,
          required: false,
        ),
      ],
    ),
    _VisitSection(
      keyName: 'sizes',
      title: 'Sizes',
      subtitle: 'Body measurements and sizes',
      icon: Icons.straighten_rounded,
      fields: [
        _SectionField('Weight (kg)', 'Enter weight'),
        _SectionField('Height (cm)', 'Enter height'),
        _SectionField('Waist (cm)', 'Enter waist measurement'),
        _SectionField('Hip (cm)', 'Enter hip measurement'),
        _SectionField('Chest (cm)', 'Enter chest measurement'),
        _SectionField(
          'Notes',
          'Additional measurements or notes',
          maxLines: 3,
          required: false,
        ),
      ],
    ),
    _VisitSection(
      keyName: 'notes',
      title: 'Notes',
      subtitle: 'Add notes for this complete visit',
      icon: Icons.notes_rounded,
      fields: [
        _SectionField(
          'Visit notes',
          'Write notes about this visit',
          maxLines: 8,
          required: false,
        ),
      ],
    ),
    _VisitSection(
      keyName: 'inbody',
      title: 'InBody',
      subtitle: 'Upload an InBody measurement image',
      icon: Icons.monitor_weight_rounded,
      fields: [],
    ),
  ];

  String get _visitsStorageKey {
    final clientId = widget.client.id;
    if (clientId != null) return 'client_visits_$clientId';
    final identity = [
      widget.client.name,
      widget.client.age,
      widget.client.number,
    ].join('|');
    return 'client_visits_${base64Url.encode(utf8.encode(identity))}';
  }

  @override
  void initState() {
    super.initState();
    _viewModel = ClientVisitsCubit(
      storageKey: _visitsStorageKey,
      clientId: widget.client.id,
    );
  }

  @override
  void dispose() {
    _viewModel.close();
    super.dispose();
  }

  Future<void> _addVisit() async {
    var visitType = 'Examination';
    final details = await showDialog<_NewVisitDetails>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Create new visit',
            style: TextStyle(color: teal, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'What type of visit is this?',
                style: TextStyle(color: teal, fontWeight: FontWeight.w700),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Examination visit',
                  style: TextStyle(color: teal, fontWeight: FontWeight.w600),
                ),
                value: 'Examination',
                groupValue: visitType,
                activeColor: teal,
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => visitType = value);
                  }
                },
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Follow-up visit',
                  style: TextStyle(color: teal, fontWeight: FontWeight.w600),
                ),
                value: 'Follow-up',
                groupValue: visitType,
                activeColor: teal,
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => visitType = value);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: sage)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: teal,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.pop(
                dialogContext,
                _NewVisitDetails(type: visitType),
              ),
              child: const Text('Create visit'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || details == null) return;

    await _viewModel.addVisit(details.type);
  }

  void _openSection(_VisitSection section) {
    final visit = _viewModel.selectedVisit;
    if (visit == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _VisitSectionScreen(
          clientName: widget.client.name,
          clientAge: widget.client.age,
          clientHeight: widget.client.height,
          visit: visit,
          section: section,
          initialValues: Map<String, String>.from(
            visit.sectionData[section.keyName] ??
                (section.keyName == 'notes' && visit.notes.isNotEmpty
                    ? <String, String>{'Visit notes': visit.notes}
                    : const <String, String>{}),
          ),
          onSave: (values) {
            _viewModel.updateSection(visit, section.keyName, values);
          },
        ),
      ),
    );
  }

  Future<void> _deleteVisit(Visit visit) async {
    final shouldDelete = await showNourConfirmationDialog(
      context,
      title: 'Delete visit?',
      message: 'This will permanently delete the visit and its saved data.',
    );

    if (shouldDelete != true || !mounted) return;

    try {
      await _viewModel.deleteVisit(visit);
    } catch (error, stackTrace) {
      debugPrint('Unable to delete visit: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to delete this visit.')),
      );
    }
  }

  int _completedSections(Visit visit) => _sections
      .where(
        (section) => (visit.sectionData[section.keyName] ?? {}).values.any(
          (value) => value.trim().isNotEmpty,
        ),
      )
      .length;

  Future<void> _downloadVisitPdf(Visit visit) async {
    try {
      const mealTimeKeys = {
        'Breakfast (7–8 AM)': 'Breakfast Time',
        'Morning Snacks (10–11 AM)': 'Morning Snacks Time',
        'Lunch (1–2 PM)': 'Lunch Time',
        'Dinner (5–6 PM)': 'Dinner Time',
        'Evening Snacks (8–9 PM)': 'Evening Snacks Time',
      };
      final document = pw.Document(theme: await _loadNourPdfTheme());
      final date = _formatDate(visit.date);
      final inBodyImages = <pw.MemoryImage>[];
      final imagePaths = _decodeInBodyImagePaths(visit.sectionData['inbody']);
      for (final imagePath in imagePaths) {
        final bytes = await _readInBodyImageBytes(imagePath);
        if (bytes != null) inBodyImages.add(pw.MemoryImage(bytes));
      }

      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (_) => [
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'NOUR',
                    style: pw.TextStyle(
                      color: PdfColor.fromHex('#055F67'),
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'YOUR HEALTH, OUR PRIORITY',
                    style: pw.TextStyle(
                      color: PdfColor.fromHex('#67917D'),
                      fontSize: 8,
                    ),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(
                    'CLIENT VISIT',
                    style: pw.TextStyle(
                      color: PdfColor.fromHex('#055F67'),
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColor.fromHex('#9EB998')),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Client: ${widget.client.name}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text('Visit date: $date'),
                  pw.SizedBox(height: 5),
                  pw.Text('Visit type: ${visit.type}'),
                  if (visit.notes.isNotEmpty) ...[
                    pw.SizedBox(height: 5),
                    pw.Text('Notes: ${visit.notes}'),
                  ],
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            ..._sections.map((section) {
              final values = visit.sectionData[section.keyName] ?? {};
              final displayTitle = _visitSectionDisplayTitle(section, values);
              final sectionChildren = <pw.Widget>[
                pw.Text(
                  displayTitle,
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#055F67'),
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                ...section.fields.map((field) {
                  final timeKey = mealTimeKeys[field.label];
                  var displayLabel = field.label;
                  if (timeKey != null) {
                    final defaultTime = field.label.substring(
                      field.label.indexOf('(') + 1,
                      field.label.indexOf(')'),
                    );
                    final time = (values[timeKey] ?? defaultTime).trim();
                    displayLabel = time.isEmpty
                        ? field.label
                              .substring(0, field.label.indexOf('('))
                              .trim()
                        : '${field.label.substring(0, field.label.indexOf('(')).trim()} ($time)';
                  }
                  final value = (values[field.label] ?? '').trim();
                  return pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 3),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.SizedBox(
                          width: 145,
                          child: pw.Text(
                            displayLabel,
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            value.isEmpty ? '—' : value,
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (section.keyName == 'inbody' && inBodyImages.isNotEmpty) ...[
                  pw.SizedBox(height: 8),
                  ...inBodyImages.map(
                    (image) => pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 8),
                      child: pw.Image(
                        image,
                        height: 320,
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                  ),
                ],
                if (section.keyName == 'inbody' && inBodyImages.isEmpty)
                  pw.Text(
                    'No InBody image available.',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
              ];
              return pw.Container(
                width: double.infinity,
                margin: const pw.EdgeInsets.only(bottom: 12),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColor.fromHex('#A9B9AE')),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: sectionChildren,
                ),
              );
            }),
            pw.Align(
              alignment: pw.Alignment.center,
              child: pw.Text(
                'Nour · Nutritional Care',
                style: pw.TextStyle(
                  color: PdfColor.fromHex('#67917D'),
                  fontSize: 8,
                ),
              ),
            ),
          ],
        ),
      );

      final safeName = widget.client.name.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );

      final fileName = 'Nour_Visit_$safeName.pdf';
      final saved = await _savePdfFile(
        bytes: await document.save(),
        fileName: fileName,
        dialogTitle: 'Save visit PDF',
      );
      if (!saved || !mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('PDF saved as $fileName.')));
    } catch (error, stackTrace) {
      debugPrint('Unable to download visit PDF: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save visit PDF: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 850;

    return BlocBuilder<ClientVisitsCubit, ClientVisitsState>(
      bloc: _viewModel,
      builder: (context, state) => Scaffold(
        backgroundColor: cream,
        appBar: isCompact
            ? AppBar(
                backgroundColor: cream,
                foregroundColor: teal,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Visit History',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      widget.client.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: sage),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    onPressed: _addVisit,
                    tooltip: 'New visit',
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              )
            : null,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            if (screenWidth < 850) return _buildCompactLayout();

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: screenWidth,
                child: Row(
                  children: [
                    // Client visit history sidebar.
                    Container(
                      width: 290,
                      padding: const EdgeInsets.fromLTRB(25, 18, 25, 24),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF5F7F2),
                        border: Border(
                          right: BorderSide(color: Color(0x339EB998)),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back_rounded),
                            color: teal,
                            padding: EdgeInsets.zero,
                            alignment: Alignment.centerLeft,
                            tooltip: 'Back',
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                Icons.spa_rounded,
                                color: sage,
                                size: 43,
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Nour',
                                    style: TextStyle(
                                      color: teal,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  Text(
                                    'YOUR HEALTH, OUR PRIORITY',
                                    style: TextStyle(
                                      color: sage,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 45),
                          Text(
                            widget.client.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: teal,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Row(
                            children: [
                              Icon(
                                Icons.history_rounded,
                                color: sage,
                                size: 18,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Visit History',
                                style: TextStyle(
                                  color: sage,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: paleGreen,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.event_available_rounded,
                                  color: teal,
                                  size: 23,
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Total Visits',
                                      style: TextStyle(
                                        color: sage,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      '${_viewModel.visits.length}',
                                      style: const TextStyle(
                                        color: teal,
                                        fontSize: 21,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          Expanded(
                            child: _viewModel.isLoading
                                ? const Center(
                                    child: CircularProgressIndicator(),
                                  )
                                : _viewModel.visits.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No visits have been recorded yet.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: sage,
                                        fontSize: 13,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    padding: EdgeInsets.zero,
                                    itemCount: _viewModel.visits.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (_, index) => _VisitTile(
                                      visit: _viewModel.visits[index],
                                      selected: identical(
                                        _viewModel.selectedVisit,
                                        _viewModel.visits[index],
                                      ),
                                      completed: _completedSections(
                                        _viewModel.visits[index],
                                      ),
                                      onDelete: () => _deleteVisit(
                                        _viewModel.visits[index],
                                      ),
                                      onTap: () => _viewModel.selectVisit(
                                        _viewModel.visits[index],
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _addVisit,
                              icon: const Icon(Icons.add_rounded),
                              label: const Text(
                                'New Visit',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: teal,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Main visit workspace.
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned(
                            top: -20,
                            right: -20,
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: 0.55,
                                child: Image.asset(
                                  'lib/assets/images/flower.png',
                                  width: 230,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          if (_viewModel.selectedVisit == null)
                            _buildWelcomeState()
                          else
                            _buildVisitDashboard(_viewModel.selectedVisit!),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCompactLayout() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Text(
                'Visits (${_viewModel.visits.length})',
                style: const TextStyle(
                  color: teal,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _addVisit,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New visit'),
              ),
            ],
          ),
        ),
        if (_viewModel.visits.isNotEmpty)
          SizedBox(
            height: 150,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: _viewModel.visits.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final visit = _viewModel.visits[index];
                return SizedBox(
                  width: 240,
                  child: _VisitTile(
                    visit: visit,
                    selected: identical(_viewModel.selectedVisit, visit),
                    completed: _completedSections(visit),
                    onDelete: () => _deleteVisit(visit),
                    onTap: () => _viewModel.selectVisit(visit),
                  ),
                );
              },
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'No visits yet. Create one to get started.',
                style: TextStyle(color: sage),
              ),
            ),
          ),
        Expanded(
          child: Stack(
            children: [
              Positioned(
                top: -20,
                right: -20,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0.35,
                    child: Image.asset(
                      'lib/assets/images/flower.png',
                      width: 150,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              if (_viewModel.selectedVisit == null)
                _buildWelcomeState()
              else
                _buildVisitDashboard(_viewModel.selectedVisit!),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWelcomeState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.spa_rounded,
              size: 65,
              color: sage.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 14),
            const Text(
              'Client tools',
              style: TextStyle(
                color: teal,
                fontSize: 23,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create a visit to manage your client journey with Nour.',
              textAlign: TextAlign.center,
              style: TextStyle(color: sage, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _addVisit,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create New Visit'),
              style: ElevatedButton.styleFrom(
                backgroundColor: teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisitDashboard(Visit visit) {
    final completed = _completedSections(visit);
    final progress = completed / _sections.length;
    final isCompact = MediaQuery.sizeOf(context).width < 850;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 18 : 42,
        isCompact ? 20 : 48,
        isCompact ? 18 : 42,
        36,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final heading = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.event_note_rounded,
                        color: sage,
                        size: 22,
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'VISIT WORKSPACE',
                        style: TextStyle(
                          color: sage,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  );
                  final actions = Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _downloadVisitPdf(visit),
                        icon: const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 18,
                        ),
                        label: const Text('Download PDF'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: teal,
                          side: BorderSide(color: sage.withValues(alpha: 0.45)),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: paleGreen,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'In progress',
                          style: TextStyle(
                            color: sage,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  );

                  if (constraints.maxWidth >= 560) {
                    return Row(children: [heading, const Spacer(), actions]);
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading,
                      const SizedBox(height: 8),
                      Align(alignment: Alignment.centerRight, child: actions),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Visit Details',
                style: TextStyle(
                  color: teal,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${widget.client.name}  •  ${_formatDate(visit.date)}',
                style: const TextStyle(color: sage, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                visit.type,
                style: const TextStyle(
                  color: teal,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (visit.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  visit.notes,
                  style: const TextStyle(color: sage, fontSize: 13),
                ),
              ],
              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: paleGreen,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isCompact)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Visit progress',
                            style: TextStyle(
                              color: sage,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$completed of ${_sections.length} sections completed',
                            style: const TextStyle(
                              color: teal,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          const Text(
                            'Visit progress',
                            style: TextStyle(
                              color: sage,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$completed of ${_sections.length} sections completed',
                            style: const TextStyle(
                              color: teal,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: Colors.white,
                        valueColor: const AlwaysStoppedAnimation<Color>(teal),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Visit Sections',
                style: TextStyle(
                  color: teal,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Open a section to add or update its information.',
                style: TextStyle(color: sage, fontSize: 13),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 650 ? 2 : 1;
                  final cardWidth =
                      (constraints.maxWidth - (columns - 1) * 16) / columns;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: _sections.map((section) {
                      final values =
                          visit.sectionData[section.keyName] ??
                          const <String, String>{};
                      final isCompleted = values.values.any(
                        (value) => value.trim().isNotEmpty,
                      );
                      return SizedBox(
                        width: cardWidth,
                        child: _ToolCard(
                          section: section,
                          displayTitle: _visitSectionDisplayTitle(
                            section,
                            values,
                          ),
                          isCompleted: isCompleted,
                          onTap: () => _openSection(section),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 28),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => _viewModel.selectVisit(null),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('Finish viewing visit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: teal,
                    side: BorderSide(color: sage.withValues(alpha: 0.45)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.section,
    required this.displayTitle,
    required this.isCompleted,
    required this.onTap,
  });

  final _VisitSection section;
  final String displayTitle;
  final bool isCompleted;
  final VoidCallback onTap;

  static const Color teal = _ClientVisitsScreenState.teal;
  static const Color sage = _ClientVisitsScreenState.sage;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: sage.withValues(alpha: 0.30)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _ClientVisitsScreenState.paleGreen,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(section.icon, color: teal, size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      style: const TextStyle(
                        color: teal,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      section.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: sage, fontSize: 11),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isCompleted
                          ? 'Completed · Edit details'
                          : '+ Add information',
                      style: TextStyle(
                        color: isCompleted ? sage : teal,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isCompleted
                    ? Icons.check_circle_rounded
                    : Icons.arrow_forward_ios_rounded,
                color: isCompleted ? sage : teal,
                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({
    required this.visit,
    required this.selected,
    required this.completed,
    required this.onDelete,
    required this.onTap,
  });

  final Visit visit;
  final bool selected;
  final int completed;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE8F0E7) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? _ClientVisitsScreenState.sage
                  : const Color(0xFFE5EDE3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.event_note_rounded,
                color: _ClientVisitsScreenState.teal,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatDate(visit.date),
                      style: const TextStyle(
                        color: _ClientVisitsScreenState.teal,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      visit.type,
                      style: const TextStyle(
                        color: _ClientVisitsScreenState.teal,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$completed / ${_ClientVisitsScreenState._sections.length} sections',
                      style: const TextStyle(
                        color: _ClientVisitsScreenState.sage,
                        fontSize: 11,
                      ),
                    ),
                    if (visit.notes.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        visit.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ClientVisitsScreenState.sage,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Visit options',
                onSelected: (value) {
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, color: Colors.red),
                        SizedBox(width: 10),
                        Text('Delete visit'),
                      ],
                    ),
                  ),
                ],
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: selected
                      ? _ClientVisitsScreenState.teal
                      : _ClientVisitsScreenState.sage,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _isNumericField(String label) {
  return label == 'Age' ||
      label.contains('(kg)') ||
      label.contains('(cm)') ||
      label == 'Blood glucose' ||
      label == 'Temperature';
}

String _visitSectionDisplayTitle(
  _VisitSection section,
  Map<String, String> values,
) {
  if (section.keyName != 'plan') return section.title;
  final dietType = values['Diet Type']?.trim() ?? '';
  return dietType.isEmpty ? 'Plan' : '$dietType Plan';
}

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(
      color: _ClientVisitsScreenState.sage,
      fontSize: 13,
    ),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(
        color: _ClientVisitsScreenState.sage.withValues(alpha: 0.28),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(
        color: _ClientVisitsScreenState.teal,
        width: 1.5,
      ),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
  );
}

String _formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

String _weekdayName(DateTime date) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return days[date.weekday - 1];
}
