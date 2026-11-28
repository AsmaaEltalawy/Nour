part of 'client_visits_screen.dart';

Future<String?> uploadInBodyImageToStorage(
  Uint8List bytes,
  String fileName,
  String userId,
  Object? clientId,
  Object? visitId,
) async {
  try {
    return await VisitRepository().uploadImage(
      bytes: bytes,
      fileName: fileName,
      userId: userId,
      clientId: clientId,
      visitId: visitId,
    );
  } catch (error) {
    debugPrint('InBody image upload error: $error');
    return null;
  }
}

String? _getImageObjectPath(String source) {
  return VisitRepository().getImageObjectPath(source);
}

Future<String?> _createReadableInBodyUrl(String source) async {
  try {
    return await VisitRepository().createReadableUrl(source);
  } catch (error) {
    debugPrint('Unable to create signed InBody image URL: $error');
    return source;
  }
}

class _VisitSectionScreen extends StatefulWidget {
  const _VisitSectionScreen({
    required this.clientName,
    required this.clientAge,
    required this.clientHeight,
    required this.visit,
    required this.section,
    required this.initialValues,
    required this.onSave,
  });

  final String clientName;
  final String clientAge;
  final String clientHeight;
  final Visit visit;
  final _VisitSection section;
  final Map<String, String> initialValues;
  final ValueChanged<Map<String, String>> onSave;

  @override
  State<_VisitSectionScreen> createState() => _VisitSectionScreenState();
}

class _VisitSectionScreenState extends State<_VisitSectionScreen> {
  static const Color teal = _ClientVisitsScreenState.teal;
  static const Color sage = _ClientVisitsScreenState.sage;
  static const Color cream = _ClientVisitsScreenState.cream;
  static const _defaultMealTimes = <String, String>{
    'Breakfast Time': '7:00 AM - 8:00 AM',
    'Morning Snacks Time': '10:00 AM - 11:00 AM',
    'Lunch Time': '1:00 PM - 2:00 PM',
    'Dinner Time': '5:00 PM - 6:00 PM',
    'Evening Snacks Time': '8:00 PM - 9:00 PM',
  };

  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  final List<String> _inBodyImagePaths = [];
  bool _isUploadingInBodyImages = false;

  String get _sectionDisplayTitle {
    if (widget.section.keyName != 'plan') return widget.section.title;
    final dietType = _controllers['Diet Type']?.text.trim() ?? '';
    return dietType.isEmpty ? 'Plan' : '$dietType Plan';
  }

  @override
  void initState() {
    super.initState();
    _inBodyImagePaths.addAll(_decodeInBodyImagePaths(widget.initialValues));
    _controllers = {
      for (final field in widget.section.fields)
        field.label: TextEditingController(
          text:
              widget.initialValues[field.label] ??
              (field.label == 'Name' || field.label == 'Patient Name'
                  ? widget.clientName
                  : field.label == 'Age'
                  ? widget.clientAge
                  : field.label == 'Height (cm)'
                  ? widget.clientHeight
                  : field.label == 'Date'
                  ? _formatDate(widget.visit.date)
                  : field.label == 'Day'
                  ? _weekdayName(widget.visit.date)
                  : ''),
        ),
      if (widget.section.keyName == 'plan')
        for (final entry in _defaultMealTimes.entries)
          entry.key: TextEditingController(
            text: widget.initialValues[entry.key] ?? entry.value,
          ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, String> _currentValues() => {
    for (final entry in _controllers.entries)
      entry.key: entry.value.text.trim(),
  };

  static const _sexOptions = ['Male', 'Female'];

  void _saveSection() {
    if (!_formKey.currentState!.validate()) return;
    final values = _currentValues();
    if (widget.section.keyName == 'inbody') {
      values['Image Paths'] = jsonEncode(_inBodyImagePaths);
    }
    widget.onSave(values);
    Navigator.pop(context);
  }

  Future<void> _pickInBodyImage() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (!mounted || result == null) return;

    setState(() => _isUploadingInBodyImages = true);

    try {
      final user = AuthRepository().currentUser;
      debugPrint('User ID: ${user?.id}');
      final userId = user?.id;
      if (userId == null) {
        throw Exception('Please sign in before uploading images.');
      }

      final uploadedUrls = <String>[];

      for (final file in result.files) {
        final bytes =
            file.bytes ??
            (file.path == null ? null : await File(file.path!).readAsBytes());
        if (bytes == null) continue;

        final imageUrl = await uploadInBodyImageToStorage(
          bytes,
          file.name,
          userId,
          widget.visit.clientId,
          widget.visit.id,
        );
        if (imageUrl != null) uploadedUrls.add(imageUrl);
      }

      if (!mounted) return;
      setState(() {
        for (final url in uploadedUrls) {
          if (!_inBodyImagePaths.contains(url)) {
            _inBodyImagePaths.add(url);
          }
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to upload InBody image: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingInBodyImages = false);
      }
    }
  }

  Future<void> _showInBodyImage(String path) async {
    final readablePath = path.startsWith('http')
        ? await _createReadableInBodyUrl(path)
        : path;
    if (!mounted || readablePath == null) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black87,
        insetPadding: const EdgeInsets.all(18),
        child: Stack(
          children: [
            SizedBox(
              width: double.infinity,
              height: MediaQuery.sizeOf(context).height * 0.8,
              child: InteractiveViewer(
                minScale: 0.7,
                maxScale: 5,
                child: readablePath.startsWith('http')
                    ? Image.network(
                        readablePath,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint('InBody image unavailable: $path\n$error');
                          return const Center(
                            child: Text(
                              'Image unavailable',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white),
                            ),
                          );
                        },
                      )
                    : Image.file(File(path), fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _downloadInBodyImage(path),
                    icon: const Icon(Icons.download_rounded),
                    color: Colors.white,
                    tooltip: 'Download image',
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded),
                    color: Colors.white,
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadInBodyImage(String sourcePath) async {
    final fileName = sourcePath.split('/').last.split('?').first;
    final destinationPath = await FilePicker.saveFile(
      dialogTitle: 'Save InBody image',
      fileName: fileName,
    );
    if (!mounted || destinationPath == null || destinationPath.isEmpty) return;

    try {
      if (sourcePath.startsWith('http')) {
        final readablePath =
            await _createReadableInBodyUrl(sourcePath) ?? sourcePath;
        final request = await HttpClient().getUrl(Uri.parse(readablePath));
        final response = await request.close();
        final bytesBuilder = BytesBuilder(copy: false);
        await for (final chunk in response) {
          bytesBuilder.add(chunk);
        }
        final bytes = bytesBuilder.takeBytes();
        await File(destinationPath).writeAsBytes(bytes);
      } else {
        await File(sourcePath).copy(destinationPath);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image downloaded successfully.')),
      );
    } on FileSystemException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to download this image.')),
      );
    }
  }

  Future<void> _removeInBodyImage(String sourcePath) async {
    final shouldDelete = await showNourConfirmationDialog(
      context,
      title: 'Delete image?',
      message: 'Are you sure you want to delete this InBody image?',
      destructiveColor: teal,
    );

    if (shouldDelete != true || !mounted) return;

    if (sourcePath.startsWith('http')) {
      final objectPath = _getImageObjectPath(sourcePath);
      if (objectPath == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to determine the Storage object path.'),
          ),
        );
        return;
      }

      try {
        debugPrint('Deleting Storage object: $objectPath');
        await VisitRepository().deleteImage(sourcePath);
        debugPrint('Image deleted successfully from Storage.');
      } catch (error) {
        if (!mounted) return;
        debugPrint('Unable to delete Storage object: $error');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to delete image from Storage: $error'),
          ),
        );
        return;
      }
    } else {
      try {
        await File(sourcePath).delete();
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _inBodyImagePaths.remove(sourcePath));

    final values = _currentValues();
    values['Image Paths'] = jsonEncode(_inBodyImagePaths);
    widget.onSave(values);
  }

  Widget _buildInBodyEditor() {
    final hasImages = _inBodyImagePaths.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 220, maxHeight: 520),
          decoration: BoxDecoration(
            color: _ClientVisitsScreenState.paleGreen,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sage.withValues(alpha: 0.3)),
          ),
          clipBehavior: Clip.antiAlias,
          child: hasImages
              ? SingleChildScrollView(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final path in _inBodyImagePaths)
                        Stack(
                          children: [
                            SizedBox(
                              width: 120,
                              height: 150,
                              child: GestureDetector(
                                onTap: () => _showInBodyImage(path),
                                child: path.startsWith('http')
                                    ? FutureBuilder<String?>(
                                        future: _createReadableInBodyUrl(path),
                                        builder: (context, snapshot) {
                                          if (snapshot.connectionState ==
                                              ConnectionState.waiting) {
                                            return const Center(
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: teal,
                                              ),
                                            );
                                          }
                                          final readablePath =
                                              snapshot.data ?? path;
                                          return Image.network(
                                            readablePath,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, error, __) {
                                              debugPrint(
                                                'InBody image unavailable: $readablePath\n$error',
                                              );
                                              return const Center(
                                                child: Text(
                                                  'Image unavailable',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(color: sage),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      )
                                    : Image.file(
                                        File(path),
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            const Center(
                                              child: Text(
                                                'Image unavailable',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(color: sage),
                                              ),
                                            ),
                                      ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: IconButton(
                                onPressed: () => _removeInBodyImage(path),
                                icon: const Icon(Icons.close_rounded),
                                color: teal,
                                tooltip: 'Remove image',
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                )
              : const Center(
                  child: Text(
                    'No InBody image selected',
                    style: TextStyle(color: sage),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isUploadingInBodyImages ? null : _pickInBodyImage,
            icon: _isUploadingInBodyImages
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file_rounded),
            label: Text(
              _isUploadingInBodyImages
                  ? 'Uploading...'
                  : (hasImages
                        ? 'Add more InBody images'
                        : 'Upload InBody images'),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: teal,
              side: BorderSide(color: sage.withValues(alpha: 0.45)),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _planField(String label, {bool multiline = false}) {
    final field = widget.section.fields.firstWhere(
      (item) => item.label == label,
    );
    if (label == 'Sex') {
      return _sexField(field, compact: true);
    }
    if (label == 'Diet Type') {
      return _dietTypeField(field);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: teal,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _controllers[label],
            style: const TextStyle(
              color: teal,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            cursorColor: teal,
            minLines: multiline ? field.maxLines : 1,
            maxLines: multiline ? field.maxLines : 1,
            keyboardType: _isNumericField(field.label)
                ? const TextInputType.numberWithOptions(decimal: false)
                : TextInputType.multiline,
            validator: (value) => _validateField(field, value),
            decoration: _inputDecoration(field.hint),
          ),
        ],
      ),
    );
  }

  Widget _dietTypeField(_SectionField field) {
    const dietTypes = [
      'Balanced',
      'Low carb',
      'Low fat',
      'High protein',
      'Vegetarian',
      'Vegan',
      'Keto',
    ];
    final currentValue = _controllers[field.label]!.text.trim();
    final options = currentValue.isNotEmpty && !dietTypes.contains(currentValue)
        ? [currentValue, ...dietTypes]
        : dietTypes;
    final selectedValue = options.contains(currentValue) ? currentValue : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.label,
            style: const TextStyle(
              color: teal,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: selectedValue,
            style: const TextStyle(
              color: teal,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: _inputDecoration(field.hint),
            items: options
                .map(
                  (dietType) => DropdownMenuItem<String>(
                    value: dietType,
                    child: Text(dietType),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _controllers[field.label]!.text = value;
                });
              }
            },
            validator: (value) => _validateField(field, value),
          ),
        ],
      ),
    );
  }

  Widget _sexField(_SectionField field, {bool compact = false}) {
    final selectedSex = _sexOptions.contains(_controllers[field.label]!.text)
        ? _controllers[field.label]!.text
        : null;
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 13 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (compact) ...[
            Text(
              field.label,
              style: const TextStyle(
                color: teal,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
          ],
          DropdownButtonFormField<String>(
            initialValue: selectedSex,
            style: const TextStyle(
              color: teal,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: _inputDecoration(field.hint),
            items: _sexOptions
                .map(
                  (sex) =>
                      DropdownMenuItem<String>(value: sex, child: Text(sex)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) _controllers[field.label]!.text = value;
            },
            validator: (value) => _validateField(field, value),
          ),
        ],
      ),
    );
  }

  Widget _planCard({
    required String title,
    required Widget child,
    IconData? icon,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 17),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: sage.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: teal, size: 19),
                const SizedBox(width: 8),
              ],
              Text(
                title,
                style: const TextStyle(
                  color: teal,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildPlanEditor() {
    const patientFields = [
      'Patient Name',
      'Age',
      'Sex',
      'Day',
      'Date',
      'Diet Type',
    ];
    const mealFields = [
      (
        name: 'Breakfast',
        field: 'Breakfast (7–8 AM)',
        timeKey: 'Breakfast Time',
        icon: Icons.free_breakfast_rounded,
      ),
      (
        name: 'Morning Snacks',
        field: 'Morning Snacks (10–11 AM)',
        timeKey: 'Morning Snacks Time',
        icon: Icons.restaurant_menu_rounded,
      ),
      (
        name: 'Lunch',
        field: 'Lunch (1–2 PM)',
        timeKey: 'Lunch Time',
        icon: Icons.lunch_dining_rounded,
      ),
      (
        name: 'Dinner',
        field: 'Dinner (5–6 PM)',
        timeKey: 'Dinner Time',
        icon: Icons.dinner_dining_rounded,
      ),
      (
        name: 'Evening Snacks',
        field: 'Evening Snacks (8–9 PM)',
        timeKey: 'Evening Snacks Time',
        icon: Icons.local_cafe_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _ClientVisitsScreenState.paleGreen,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'NOUR',
                style: TextStyle(
                  color: teal,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'YOUR HEALTH, OUR PRIORITY',
                style: TextStyle(
                  color: sage,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 17),
              Text(
                _sectionDisplayTitle,
                style: const TextStyle(
                  color: teal,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Complete the patient details and add food items for each meal.',
                style: TextStyle(color: sage, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 17),
        _planCard(
          title: 'Patient Information',
          icon: Icons.badge_outlined,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 560 ? 2 : 1;
              final gap = 14.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                children: patientFields
                    .map(
                      (label) =>
                          SizedBox(width: width, child: _planField(label)),
                    )
                    .toList(),
              );
            },
          ),
        ),
        ...mealFields.map(
          (meal) => _planCard(
            title: meal.name,
            icon: meal.icon,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _controllers[meal.timeKey],
                  style: const TextStyle(
                    color: teal,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  cursorColor: teal,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration('e.g. 7:00 AM - 8:00 AM')
                      .copyWith(
                        labelText: 'Meal time',
                        prefixIcon: const Icon(Icons.schedule_rounded),
                      ),
                ),
                const SizedBox(height: 9),
                _planField(meal.field, multiline: true),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _downloadPlanPdf() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final values = _currentValues();
      final document = pw.Document(theme: await _loadNourPdfTheme());
      final meals = <(String, String, String)>[
        ('Breakfast', 'Breakfast (7–8 AM)', 'Breakfast Time'),
        ('Morning Snacks', 'Morning Snacks (10–11 AM)', 'Morning Snacks Time'),
        ('Lunch', 'Lunch (1–2 PM)', 'Lunch Time'),
        ('Dinner', 'Dinner (5–6 PM)', 'Dinner Time'),
        ('Evening Snacks', 'Evening Snacks (8–9 PM)', 'Evening Snacks Time'),
      ];

      pw.Widget detail(String label, String key) {
        final value = (values[key] ?? '').trim();
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 125,
                child: pw.Text(
                  label,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9,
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
      }

      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(30),
          build: (context) => [
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'NOUR',
                    style: pw.TextStyle(
                      fontSize: 23,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#055F67'),
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'YOUR HEALTH, OUR PRIORITY',
                    style: pw.TextStyle(
                      fontSize: 8,
                      letterSpacing: 1.4,
                      color: PdfColor.fromHex('#67917D'),
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text(
                    _sectionDisplayTitle.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#055F67'),
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColor.fromHex('#9EB9A8')),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'PATIENT INFORMATION',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#055F67'),
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  detail('Patient Name', 'Patient Name'),
                  detail('Age', 'Age'),
                  detail('Sex', 'Sex'),
                  detail('Day / Date', 'Day'),
                  detail('Date', 'Date'),
                  detail('Diet Type', 'Diet Type'),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            ...meals.map((meal) {
              final value = (values[meal.$2] ?? '').trim();
              final time = (values[meal.$3] ?? '').trim();
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 9),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: PdfColor.fromHex('#A9B9AE'),
                    width: 0.8,
                  ),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: 5,
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        constraints: const pw.BoxConstraints(minHeight: 68),
                        child: pw.Text(
                          value.isEmpty ? ' ' : value,
                          style: const pw.TextStyle(
                            fontSize: 9,
                            lineSpacing: 3,
                          ),
                        ),
                      ),
                    ),
                    pw.Container(
                      width: 0.8,
                      color: PdfColor.fromHex('#A9B9AE'),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Container(
                        height: 68,
                        color: PdfColor.fromHex('#E8F0E7'),
                        padding: const pw.EdgeInsets.all(8),
                        alignment: pw.Alignment.center,
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            pw.Text(
                              meal.$1,
                              textAlign: pw.TextAlign.center,
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromHex('#055F67'),
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            if (time.isNotEmpty)
                              pw.Text(
                                time,
                                textAlign: pw.TextAlign.center,
                                style: const pw.TextStyle(fontSize: 8),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 16),
            pw.Center(
              child: pw.Text(
                'Nour · Nutritional Care',
                style: pw.TextStyle(
                  fontSize: 8,
                  color: PdfColor.fromHex('#67917D'),
                ),
              ),
            ),
          ],
        ),
      );

      widget.onSave(values);
      final safeName = (values['Patient Name'] ?? 'Client').replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );
      final fileName = 'Nour_Nutritional_Plan_$safeName.pdf';
      final saved = await _savePdfFile(
        bytes: await document.save(),
        fileName: fileName,
        dialogTitle: 'Save nutritional plan PDF',
      );
      if (!saved || !mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('PDF saved as $fileName.')));
    } catch (error, stackTrace) {
      debugPrint('Unable to download nutritional plan PDF: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save nutritional plan PDF: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        iconTheme: const IconThemeData(color: teal),
        title: Text(
          _sectionDisplayTitle,
          style: const TextStyle(color: teal, fontWeight: FontWeight.w700),
        ),
        actions: widget.section.keyName == 'plan'
            ? [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton.icon(
                    onPressed: _downloadPlanPdf,
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 19),
                    label: const Text('Download PDF'),
                    style: TextButton.styleFrom(foregroundColor: teal),
                  ),
                ),
              ]
            : null,
      ),
      body: Stack(
        children: [
          Positioned(
            top: -35,
            right: -35,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.35,
                child: Image.asset(
                  'lib/assets/images/flower.png',
                  width: 190,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                MediaQuery.sizeOf(context).width < 400 ? 16 : 28,
                20,
                MediaQuery.sizeOf(context).width < 400 ? 16 : 28,
                32,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: _ClientVisitsScreenState.paleGreen,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(widget.section.icon, color: teal, size: 28),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _sectionDisplayTitle,
                        style: const TextStyle(
                          color: teal,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${widget.clientName}  •  ${_formatDate(widget.visit.date)}',
                        style: const TextStyle(color: sage, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.section.subtitle,
                        style: const TextStyle(color: sage, fontSize: 14),
                      ),
                      const SizedBox(height: 26),
                      if (widget.section.keyName == 'plan')
                        _buildPlanEditor()
                      else if (widget.section.keyName == 'inbody')
                        _buildInBodyEditor()
                      else
                        ...widget.section.fields.map(
                          (field) => Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  field.label,
                                  style: const TextStyle(
                                    color: teal,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                field.label == 'Sex'
                                    ? _sexField(field)
                                    : TextFormField(
                                        controller: _controllers[field.label],
                                        style: const TextStyle(
                                          color: teal,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        cursorColor: teal,
                                        minLines: field.maxLines,
                                        maxLines: field.maxLines,
                                        keyboardType:
                                            _isNumericField(field.label)
                                            ? const TextInputType.numberWithOptions(
                                                decimal: true,
                                              )
                                            : TextInputType.multiline,
                                        validator: (value) =>
                                            _validateField(field, value),
                                        decoration: _inputDecoration(
                                          field.hint,
                                        ),
                                      ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _saveSection,
                          icon: const Icon(Icons.save_rounded),
                          label: const Text(
                            'Save Section',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: teal,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _validateField(_SectionField field, String? value) {
    final trimmedValue = value?.trim() ?? '';
    if (field.required && trimmedValue.isEmpty) {
      return '${field.label} is required.';
    }
    if (trimmedValue.isEmpty) return null;

    if (field.label == 'Age') {
      final age = int.tryParse(trimmedValue);
      if (age == null || age <= 0) {
        return 'Enter a valid whole number for age.';
      }
    } else if (_isNumericField(field.label)) {
      final number = double.tryParse(trimmedValue);
      if (number == null || number <= 0) {
        return 'Enter a valid positive number.';
      }
    }

    return null;
  }
}
