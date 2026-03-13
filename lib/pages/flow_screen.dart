import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:vastucompass/core/compass_directions.dart';
import 'package:vastucompass/widgets/alignment_compass_stage.dart';
import 'package:vastucompass/widgets/compass_dial.dart';
import 'package:vastucompass/widgets/labeled_slider.dart';

class FlowScreen extends StatefulWidget {
  const FlowScreen({super.key, this.initialStep = 0});

  final int initialStep;

  @override
  State<FlowScreen> createState() => _FlowScreenState();
}

class _FlowScreenState extends State<FlowScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final GlobalKey _pdfPreviewKey = GlobalKey();
  StreamSubscription<CompassEvent>? _compassSubscription;
  final List<String> _steps = const [
    'Calibration',
    'Insert Image',
    'Align Image',
    'Main Compass Screen',
    'Save / Share Layout',
  ];

  int _stepIndex = 0;
  double _heading = 0;
  XFile? _layoutImage;
  Size? _layoutImageSize;
  double _rotation = 0;
  double _scale = 1;
  double _offsetX = 0;
  double _offsetY = 0;
  bool _isSaved = false;
  bool _isPickingImage = false;
  bool _isExportingPdf = false;
  File? _lastSavedPdfFile;
  bool _sensorAvailable = false;
  bool _useAutoHeading = true;
  double? _latestSensorHeading;
  DateTime? _savedAt;
  DateTime? _lastSensorUpdate;
  List<Offset> _manualDiagonalPoints = <Offset>[];
  final List<List<Offset>> _manualPointsUndoStack = <List<Offset>>[];
  final List<List<Offset>> _manualPointsRedoStack = <List<Offset>>[];
  static const List<Color> _stepAccents = <Color>[
    Color(0xFF4FC3F7),
    Color(0xFFFFB74D),
    Color(0xFF81C784),
    Color(0xFFBA68C8),
    Color(0xFF4DD0E1),
  ];

  CompassPoint get _direction => CompassDirections.fromHeading(_heading);
  bool get _hasFreshSensorUpdate =>
      _lastSensorUpdate != null &&
      DateTime.now().difference(_lastSensorUpdate!) <
          const Duration(seconds: 5);

  @override
  void initState() {
    super.initState();
    _stepIndex = widget.initialStep.clamp(0, _steps.length - 1);
    _startCompassHardwareTracking();
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      setState(() => _isPickingImage = true);
      final file = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final decodedSize = await _decodeImageSize(file);
      setState(() {
        _layoutImage = file;
        _layoutImageSize = decodedSize;
        _isSaved = false;
        _manualDiagonalPoints = <Offset>[];
        _manualPointsUndoStack.clear();
        _manualPointsRedoStack.clear();
      });
      _showMessage('Image selected successfully.');
    } catch (_) {
      _showMessage('Unable to open gallery. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  Future<Size?> _decodeImageSize(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final size = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      frame.image.dispose();
      codec.dispose();
      return size;
    } catch (_) {
      return null;
    }
  }

  void _startCompassHardwareTracking() {
    _compassSubscription?.cancel();
    setState(() => _sensorAvailable = false);
    final stream = FlutterCompass.events;

    if (stream == null) {
      setState(() => _sensorAvailable = false);
      return;
    }

    _compassSubscription = stream.listen(
      (event) {
        final heading = _extractHeading(event);
        if (heading == null) return;
        if (!mounted) return;
        setState(() {
          _latestSensorHeading = heading;
          if (_useAutoHeading) {
            _heading = heading;
          }
          _sensorAvailable = true;
          _lastSensorUpdate = DateTime.now();
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _sensorAvailable = false);
      },
    );
  }

  double? _extractHeading(CompassEvent event) {
    final dynamic dynamicEvent = event;
    final heading = dynamicEvent.heading;
    if (heading is num) {
      final value = heading.toDouble();
      if (value.isNaN || value.isInfinite) return null;
      return ((value % 360) + 360) % 360;
    }
    return null;
  }

  void _detectDirectionFromSensor() {
    if (_useAutoHeading && (!_sensorAvailable || !_hasFreshSensorUpdate)) {
      _showMessage(
        'No live compass data. Use a physical device, enable motion/location, and move in figure-8.',
      );
      return;
    }
    _showMessage(
      'Detected direction: ${_direction.longLabel} (${_heading.toStringAsFixed(0)}deg)',
    );
  }

  void _setHeadingMode(bool useAuto) {
    setState(() {
      _useAutoHeading = useAuto;
      if (_useAutoHeading && _latestSensorHeading != null) {
        _heading = _latestSensorHeading!;
      }
    });
  }

  Future<void> _shareLayout() async {
    final summary = StringBuffer()
      ..writeln('Vastu Compass Layout Summary')
      ..writeln(
        'Direction: ${_direction.longLabel} (${_direction.shortLabel}) '
        '(${_heading.toStringAsFixed(0)}deg)',
      )
      ..writeln('Rotation: ${_rotation.toStringAsFixed(2)}')
      ..writeln('Scale: ${_scale.toStringAsFixed(2)}')
      ..writeln('Offset X: ${_offsetX.toStringAsFixed(2)}')
      ..writeln('Offset Y: ${_offsetY.toStringAsFixed(2)}')
      ..writeln('Saved: ${_isSaved ? 'Yes' : 'No'}')
      ..writeln(
        'Saved At: ${_savedAt != null ? _savedAt!.toLocal().toString() : 'Not saved yet'}',
      );

    try {
      final ShareParams params = Platform.isIOS || Platform.isMacOS
          ? ShareParams(
              text: summary.toString(),
              sharePositionOrigin: _shareOriginRect(),
            )
          : ShareParams(text: summary.toString());
      await SharePlus.instance.share(params);
    } catch (_) {
      _showMessage('Unable to share right now. Please try again.');
    }
  }

  Future<Uint8List?> _buildLayoutPdfBytes() async {
    Object? lastCaptureError;

    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return null;
        RenderObject? renderObject = _pdfPreviewKey.currentContext
            ?.findRenderObject();
        if (renderObject is! RenderRepaintBoundary) {
          throw StateError('Preview boundary is not ready.');
        }
        if (renderObject.debugNeedsPaint || renderObject.size.isEmpty) {
          await Future<void>.delayed(
            Duration(milliseconds: 50 + (attempt * 35)),
          );
          continue;
        }

        final ui.Image image = await renderObject.toImage(pixelRatio: 2.0);
        final ByteData? byteData = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        image.dispose();
        final Uint8List? pngBytes = byteData?.buffer.asUint8List();
        if (pngBytes == null) {
          throw StateError('Preview image bytes are empty.');
        }

        final pdf = pw.Document();
        final memoryImage = pw.MemoryImage(pngBytes);
        pdf.addPage(
          pw.Page(
            margin: const pw.EdgeInsets.all(20),
            build: (context) =>
                pw.Center(child: pw.Image(memoryImage, fit: pw.BoxFit.contain)),
          ),
        );
        return pdf.save();
      } catch (e) {
        lastCaptureError = e;
        final isLateInit = e.runtimeType.toString().contains(
          'LateInitializationError',
        );
        await Future<void>.delayed(
          Duration(
            milliseconds: isLateInit
                ? 70 + (attempt * 40)
                : 60 + (attempt * 30),
          ),
        );
      }
    }

    _showMessage(
      'Unable to capture layout preview. Please wait a second and try again.',
    );
    final composedFallback = await _buildComposedPdfWithCompass();
    if (composedFallback != null) {
      _showMessage('Used reliable PDF fallback with compass overlay.');
      return composedFallback;
    }
    if (lastCaptureError != null) {
      throw Exception('Preview capture failed: ${lastCaptureError.toString()}');
    }
    return null;
  }

  Future<Uint8List?> _buildComposedPdfWithCompass() async {
    final image = _layoutImage;
    if (image == null) return null;
    try {
      final roomBytes = await image.readAsBytes();
      if (roomBytes.isEmpty) return null;
      final compassAsset = await rootBundle.load(
        'assets/images/Vastu-Chakra-201-1024x1024.png',
      );
      final compassBytes = compassAsset.buffer.asUint8List();

      const canvasSize = 420.0;
      const dialSize = canvasSize - 20.0;
      final aspectRatio =
          _layoutImageSize == null || _layoutImageSize!.height == 0
          ? 1.0
          : _layoutImageSize!.width / _layoutImageSize!.height;
      final imageHeight =
          canvasSize / math.sqrt((aspectRatio * aspectRatio) + 1);
      final imageWidth = imageHeight * aspectRatio;
      final effectiveScale = math.min(_scale, 1.0);
      final pdfImageRotation = -_rotation * math.pi;
      final pdfDialRotation = _heading * math.pi / 180;
      final manualOffset = Offset(
        _offsetX * canvasSize * 0.25,
        _offsetY * canvasSize * 0.25,
      );
      final selectedCenter = _selectedCenterNormalized();
      final autoCenterOffset = selectedCenter == null
          ? Offset.zero
          : _rotatedOffset(
              dx: (0.5 - selectedCenter.dx) * imageWidth * effectiveScale,
              dy: (0.5 - selectedCenter.dy) * imageHeight * effectiveScale,
              angle: pdfImageRotation,
            );
      final imageOffset = manualOffset + autoCenterOffset;

      final pdf = pw.Document();
      final compassImage = pw.MemoryImage(compassBytes);
      final roomImage = pw.MemoryImage(roomBytes);
      pdf.addPage(
        pw.Page(
          margin: const pw.EdgeInsets.all(20),
          build: (context) => pw.Center(
            child: pw.Container(
              width: canvasSize,
              height: canvasSize,
              child: pw.Stack(
                alignment: pw.Alignment.center,
                children: [
                  pw.Transform.translate(
                    offset: PdfPoint(imageOffset.dx, imageOffset.dy),
                    child: pw.Transform.rotate(
                      angle: pdfImageRotation,
                      child: pw.Transform.scale(
                        scale: effectiveScale,
                        child: pw.Opacity(
                          opacity: 0.72,
                          child: pw.Image(
                            roomImage,
                            width: imageWidth,
                            height: imageHeight,
                            fit: pw.BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  pw.Center(
                    child: pw.Transform.rotate(
                      angle: pdfDialRotation,
                      child: pw.Image(
                        compassImage,
                        width: dialSize,
                        height: dialSize,
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return pdf.save();
    } catch (_) {
      return null;
    }
  }

  Future<List<Directory>> _candidatePdfDirectories() async {
    final candidates = <Directory>[];
    final seen = <String>{};

    Future<void> addDir(Future<Directory?> Function() getter) async {
      try {
        final dir = await getter();
        if (dir == null) return;
        final path = dir.path;
        if (seen.contains(path)) return;
        seen.add(path);
        candidates.add(dir);
      } catch (_) {}
    }

    await addDir(() => getApplicationDocumentsDirectory());
    if (Platform.isAndroid) {
      await addDir(() => getExternalStorageDirectory());
      await addDir(() => getDownloadsDirectory());
    }
    return candidates;
  }

  Future<File> _writePdfToBestLocation(
    Uint8List pdfBytes,
    String fileName,
  ) async {
    final dirs = await _candidatePdfDirectories();
    Object? lastError;

    for (final dir in dirs) {
      try {
        await dir.create(recursive: true);
        final file = File('${dir.path}/$fileName');
        await file.writeAsBytes(pdfBytes, flush: true);
        return file;
      } catch (e) {
        lastError = e;
      }
    }
    try {
      final temp = await getTemporaryDirectory();
      await temp.create(recursive: true);
      final file = File('${temp.path}/$fileName');
      await file.writeAsBytes(pdfBytes, flush: true);
      return file;
    } catch (e) {
      lastError = e;
    }
    throw Exception('Unable to write PDF to available directories. $lastError');
  }

  Future<File?> _saveLayoutPdfFile() async {
    if (_layoutImage == null) {
      _showMessage('Insert and align an image before exporting PDF.');
      return null;
    }

    setState(() => _isExportingPdf = true);
    try {
      final pdfBytes = await _buildLayoutPdfBytes();
      if (pdfBytes == null) return null;
      final fileName =
          'vastu_layout_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = await _writePdfToBestLocation(pdfBytes, fileName);

      setState(() {
        _isSaved = true;
        _savedAt = DateTime.now();
        _lastSavedPdfFile = file;
      });
      _showMessage('PDF saved successfully to: ${file.path}');
      return file;
    } catch (e) {
      _showMessage('PDF export failed: $e');
      return null;
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Future<void> _exportLayoutAsPdf() async {
    await _saveLayoutPdfFile();
  }

  Future<void> _shareSavedPdf() async {
    final file = await _saveLayoutPdfFile();
    if (file == null) return;
    await _sharePdfFile(file);
  }

  Future<void> _sharePdfFile(File file) async {
    final name = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'vastu_layout.pdf';
    try {
      final pdfXFile = XFile(
        file.path,
        mimeType: 'application/pdf',
        name: name,
      );
      final ShareParams params = Platform.isIOS || Platform.isMacOS
          ? ShareParams(
              files: [pdfXFile],
              text: 'Vastu Compass Layout PDF',
              sharePositionOrigin: _shareOriginRect(),
            )
          : ShareParams(files: [pdfXFile], text: 'Vastu Compass Layout PDF');
      await SharePlus.instance.share(params);
    } catch (_) {
      try {
        final pdfBytes = await file.readAsBytes();
        final pdfXFile = XFile.fromData(
          pdfBytes,
          mimeType: 'application/pdf',
          name: name,
        );
        final ShareParams fallback = Platform.isIOS || Platform.isMacOS
            ? ShareParams(
                files: [pdfXFile],
                text: 'Vastu Compass Layout PDF',
                sharePositionOrigin: _shareOriginRect(),
              )
            : ShareParams(files: [pdfXFile], text: 'Vastu Compass Layout PDF');
        await SharePlus.instance.share(fallback);
      } catch (e) {
        _showMessage('Sharing failed: $e\nPDF saved at: ${file.path}');
      }
    }
  }

  Future<void> _saveAndSharePdf() async {
    final file = await _saveLayoutPdfFile();
    if (file == null) return;
    await _sharePdfFile(file);
  }

  Rect _shareOriginRect() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) {
      return const Rect.fromLTWH(0, 0, 1, 1);
    }
    final origin = box.localToGlobal(Offset.zero);
    return origin & box.size;
  }

  void _nextStep() {
    if (_stepIndex == _steps.length - 1) return;
    if ((_stepIndex == 1 || _stepIndex == 2) && _layoutImage == null) {
      _showMessage('Please insert a layout image before continuing.');
      return;
    }
    if (_stepIndex == 2 && _manualDiagonalPoints.length < 4) {
      _showMessage('Please select 4 corner points manually before continuing.');
      return;
    }
    setState(() {
      _stepIndex += 1;
    });
  }

  void _prevStep() {
    if (_stepIndex == 0) return;
    setState(() {
      _stepIndex -= 1;
    });
  }

  void _resetAlignment() {
    setState(() {
      _rotation = 0;
      _scale = 1;
      _offsetX = 0;
      _offsetY = 0;
      _isSaved = false;
      _manualDiagonalPoints = <Offset>[];
      _manualPointsUndoStack.clear();
      _manualPointsRedoStack.clear();
    });
    _showMessage('Alignment reset.');
  }

  void _addManualDiagonalPoint(Offset point) {
    if (_manualDiagonalPoints.length >= 4) {
      _showMessage('4 points already selected. Drag points to refine.');
      return;
    }
    final next = <Offset>[..._manualDiagonalPoints, point];
    _commitManualPoints(next);
  }

  void _updateManualDiagonalPoint(int index, Offset point) {
    if (index < 0 || index >= _manualDiagonalPoints.length) return;
    final updated = <Offset>[..._manualDiagonalPoints];
    if ((updated[index] - point).distanceSquared < 0.0000001) return;
    updated[index] = point;
    _commitManualPoints(updated);
  }

  bool get _canUndoManualPoints => _manualPointsUndoStack.isNotEmpty;
  bool get _canRedoManualPoints => _manualPointsRedoStack.isNotEmpty;

  void _commitManualPoints(List<Offset> next) {
    _manualPointsUndoStack.add(<Offset>[..._manualDiagonalPoints]);
    if (_manualPointsUndoStack.length > 120) {
      _manualPointsUndoStack.removeAt(0);
    }
    _manualPointsRedoStack.clear();
    setState(() {
      _manualDiagonalPoints = next;
      _isSaved = false;
    });
  }

  void _undoManualPoints() {
    if (_manualPointsUndoStack.isEmpty) return;
    final previous = _manualPointsUndoStack.removeLast();
    _manualPointsRedoStack.add(<Offset>[..._manualDiagonalPoints]);
    setState(() {
      _manualDiagonalPoints = previous;
      _isSaved = false;
    });
  }

  void _redoManualPoints() {
    if (_manualPointsRedoStack.isEmpty) return;
    final next = _manualPointsRedoStack.removeLast();
    _manualPointsUndoStack.add(<Offset>[..._manualDiagonalPoints]);
    setState(() {
      _manualDiagonalPoints = next;
      _isSaved = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    if (_stepIndex == 4) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = _stepAccents[_stepIndex];
    return Scaffold(
      appBar: AppBar(
        title: Text(_steps[_stepIndex]),
        centerTitle: true,
        backgroundColor: accent.withValues(alpha: 0.16),
        surfaceTintColor: Colors.transparent,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D1B2A), Color(0xFF1B263B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    _stepIndex == 3 ? 0 : 16,
                    16,
                    _stepIndex == 3 ? 0 : 16,
                    0,
                  ),
                  child: _buildStepContent(),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _stepIndex == 0 ? null : _prevStep,
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: accent),
                        onPressed: _stepIndex == _steps.length - 1
                            ? null
                            : _nextStep,
                        child: Text(
                          _stepIndex == _steps.length - 2 ? 'Finish' : 'Next',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_stepIndex) {
      case 0:
        return _buildCalibrationStep();
      case 1:
        return _buildInsertImageStep();
      case 2:
        return _buildAlignImageStep();
      case 3:
        return _buildMainCompassStep();
      case 4:
        return _buildSaveShareStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCalibrationStep() {
    final accent = _stepAccents[0];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepBanner(
              title: 'Calibration',
              subtitle: 'Prepare sensor and lock stable heading data.',
              icon: Icons.sensors_rounded,
              accent: accent,
            ),
            const SizedBox(height: 14),
            const Text(
              'Move your phone in a figure-8 pattern to calibrate sensor response.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 18),
            LinearProgressIndicator(
              value: _hasFreshSensorUpdate ? 1 : 0.12,
              color: accent,
            ),
            const SizedBox(height: 10),
            Text(
              _hasFreshSensorUpdate
                  ? 'Sensor status: Live hardware heading'
                  : 'Sensor status: Waiting for live compass data',
            ),
            const SizedBox(height: 8),
            Text(
              'Current heading: ${_heading.toStringAsFixed(0)}deg (${_direction.shortLabel})',
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _detectDirectionFromSensor,
                icon: const Icon(Icons.tune_rounded),
                style: FilledButton.styleFrom(backgroundColor: accent),
                label: const Text('Check Sensor Calibration'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainCompassStep() {
    final accent = _stepAccents[3];
    return Column(
      children: [
        _buildStepBanner(
          title: 'Main Compass',
          subtitle: 'Live orientation preview with room plan overlay.',
          icon: Icons.explore_rounded,
          accent: accent,
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compassSize = math.min(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              return Center(
                child: _buildCompassWithImage(
                  compassSize,
                  showDialShadow: false,
                  clipImageToCircle: false,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${_heading.toStringAsFixed(0)}deg  ${_direction.shortLabel}'
          ' (${_direction.longLabel})',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          _sensorAvailable
              ? 'Live hardware compass is active'
              : 'Waiting for hardware compass...',
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 8),
        _buildHeadingModeControls(),
        if (!_useAutoHeading)
          Slider(
            value: _heading,
            min: 0,
            max: 359,
            onChanged: (value) => setState(() => _heading = value),
          ),
      ],
    );
  }

  Widget _buildInsertImageStep() {
    final accent = _stepAccents[1];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepBanner(
              title: 'Insert Image',
              subtitle: 'Upload a floor plan before alignment.',
              icon: Icons.add_photo_alternate_rounded,
              accent: accent,
            ),
            const SizedBox(height: 10),
            const Text(
              'Upload your room/floor layout to align against compass direction.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  color: const Color(0x33123652),
                  width: double.infinity,
                  child: _layoutImage == null
                      ? const Center(
                          child: Text(
                            'No image selected',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : Image.file(
                          File(_layoutImage!.path),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text(
                              'Could not load selected image.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isPickingImage ? null : _pickImage,
                icon: const Icon(Icons.add_photo_alternate_rounded),
                style: FilledButton.styleFrom(backgroundColor: accent),
                label: Text(
                  _isPickingImage
                      ? 'Opening Gallery...'
                      : 'Insert Image From Gallery',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlignImageStep() {
    final accent = _stepAccents[2];
    return Column(
      children: [
        _buildStepBanner(
          title: 'Align Image',
          subtitle: 'Mark 4 corners, then refine with rotation and scale.',
          icon: Icons.architecture_rounded,
          accent: accent,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _layoutImage == null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    color: const Color(0x33123652),
                    width: double.infinity,
                    child: const Center(
                      child: Text(
                        'Please insert an image first',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                )
              : AlignmentCompassStage(
                  heading: _heading,
                  imagePath: _layoutImage!.path,
                  imageSize: _layoutImageSize,
                  rotationTurns: _rotation,
                  scale: _scale,
                  offsetX: _offsetX,
                  offsetY: _offsetY,
                  manualPoints: _manualDiagonalPoints,
                  onPointSelected: _addManualDiagonalPoint,
                  onPointUpdated: _updateManualDiagonalPoint,
                ),
        ),
        const SizedBox(height: 8),
        Text(
          _manualDiagonalPoints.length < 4
              ? 'Tap 4 corners manually: 1, 2, 3, 4.'
              : 'Drag corner points with your finger to stretch/refine.',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _canUndoManualPoints ? _undoManualPoints : null,
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Undo'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _canRedoManualPoints ? _redoManualPoints : null,
                icon: const Icon(Icons.redo_rounded),
                label: const Text('Redo'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _resetAlignment,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LabeledSlider(
          label: 'Rotation',
          value: _rotation,
          min: -1,
          max: 1,
          onChanged: (v) => setState(() => _rotation = v),
        ),
        LabeledSlider(
          label: 'Scale',
          value: _scale,
          min: 0.5,
          max: 2,
          onChanged: (v) => setState(() => _scale = v),
        ),
      ],
    );
  }

  Widget _buildSaveShareStep() {
    final accent = _stepAccents[4];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepBanner(
              title: 'Save / Share Layout',
              subtitle: 'Generate PDF and share aligned result.',
              icon: Icons.ios_share_rounded,
              accent: accent,
            ),
            const SizedBox(height: 8),
            Text(
              'Direction: ${_direction.longLabel} (${_direction.shortLabel})\n'
              'Heading: ${_heading.toStringAsFixed(0)}deg\n'
              'Image selected: ${_layoutImage != null ? 'Yes' : 'No'}\n'
              'Saved: ${_isSaved ? 'Yes' : 'No'}'
              '${_savedAt != null ? '\nSaved at: ${_savedAt!.toLocal()}' : ''}',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compassSize = math.min(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  return Center(
                    child: RepaintBoundary(
                      key: _pdfPreviewKey,
                      child: _buildCompassWithImage(
                        compassSize,
                        showDialShadow: false,
                        clipImageToCircle: false,
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isExportingPdf ? null : _saveAndSharePdf,
                icon: const Icon(Icons.save_rounded),
                style: FilledButton.styleFrom(backgroundColor: accent),
                label: const Text('Save + Share PDF'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isExportingPdf ? null : _exportLayoutAsPdf,
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(
                  _isExportingPdf ? 'Saving PDF...' : 'Save PDF To Files',
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isExportingPdf ? null : _shareSavedPdf,
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Share Saved PDF'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _shareLayout,
                icon: const Icon(Icons.text_snippet_rounded),
                label: const Text('Share Text Summary'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBanner({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.34),
            accent.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '${_stepIndex + 1}/${_steps.length}',
            style: TextStyle(color: accent, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildCompassWithImage(
    double size, {
    bool showDialShadow = true,
    bool clipImageToCircle = true,
  }) {
    final hasImage = _layoutImage != null;
    final aspectRatio =
        _layoutImageSize == null || _layoutImageSize!.height == 0
        ? 1.0
        : _layoutImageSize!.width / _layoutImageSize!.height;
    final imageHeight = size / math.sqrt((aspectRatio * aspectRatio) + 1);
    final imageWidth = imageHeight * aspectRatio;
    final manualOffset = Offset(_offsetX * size * 0.25, _offsetY * size * 0.25);
    final selectedCenter = _selectedCenterNormalized();
    final effectiveScale = math.min(_scale, 1.0);
    final autoCenterOffset = selectedCenter == null
        ? Offset.zero
        : _rotatedOffset(
            dx: (0.5 - selectedCenter.dx) * imageWidth * effectiveScale,
            dy: (0.5 - selectedCenter.dy) * imageHeight * effectiveScale,
            angle: _rotation * math.pi,
          );
    final imageOffset = manualOffset + autoCenterOffset;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (hasImage)
            (clipImageToCircle
                ? ClipOval(
                    clipBehavior: Clip.hardEdge,
                    child: Transform.translate(
                      offset: imageOffset,
                      child: Transform.rotate(
                        angle: _rotation * math.pi,
                        child: Transform.scale(
                          scale: effectiveScale,
                          child: Image.file(
                            File(_layoutImage!.path),
                            width: imageWidth,
                            height: imageHeight,
                            fit: BoxFit.contain,
                            opacity: const AlwaysStoppedAnimation(0.72),
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  )
                : Transform.translate(
                    offset: imageOffset,
                    child: Transform.rotate(
                      angle: _rotation * math.pi,
                      child: Transform.scale(
                        scale: effectiveScale,
                        child: Image.file(
                          File(_layoutImage!.path),
                          width: imageWidth,
                          height: imageHeight,
                          fit: BoxFit.contain,
                          opacity: const AlwaysStoppedAnimation(0.72),
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  )),
          CompassDial(
            heading: _heading,
            size: size,
            showShadow: showDialShadow,
          ),
        ],
      ),
    );
  }

  Widget _buildHeadingModeControls() {
    final bool autoDisabled = !_sensorAvailable && _latestSensorHeading == null;
    return Row(
      children: [
        Expanded(
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(value: true, label: Text('Auto')),
              ButtonSegment<bool>(value: false, label: Text('Manual')),
            ],
            selected: {_useAutoHeading},
            onSelectionChanged: (selection) {
              final selected = selection.first;
              if (selected && autoDisabled) {
                _showMessage(
                  'Auto mode unavailable: waiting for compass sensor.',
                );
                return;
              }
              _setHeadingMode(selected);
            },
          ),
        ),
      ],
    );
  }

  Offset? _selectedCenterNormalized() {
    if (_manualDiagonalPoints.length != 4) return null;
    final ordered = _orderCornersClockwise(_manualDiagonalPoints);
    return _lineIntersectionNormalized(
      ordered[0],
      ordered[2],
      ordered[1],
      ordered[3],
    );
  }

  List<Offset> _orderCornersClockwise(List<Offset> points) {
    final center = points.reduce((a, b) => a + b) / points.length.toDouble();
    final sorted = <Offset>[...points];
    sorted.sort((a, b) {
      final angleA = math.atan2(a.dy - center.dy, a.dx - center.dx);
      final angleB = math.atan2(b.dy - center.dy, b.dx - center.dx);
      return angleA.compareTo(angleB);
    });
    return sorted;
  }

  Offset? _lineIntersectionNormalized(Offset a, Offset b, Offset c, Offset d) {
    final denominator =
        (a.dx - b.dx) * (c.dy - d.dy) - (a.dy - b.dy) * (c.dx - d.dx);
    if (denominator.abs() < 0.000001) return null;

    final xNumerator =
        (a.dx * b.dy - a.dy * b.dx) * (c.dx - d.dx) -
        (a.dx - b.dx) * (c.dx * d.dy - c.dy * d.dx);
    final yNumerator =
        (a.dx * b.dy - a.dy * b.dx) * (c.dy - d.dy) -
        (a.dy - b.dy) * (c.dx * d.dy - c.dy * d.dx);

    return Offset(
      (xNumerator / denominator).clamp(0.0, 1.0),
      (yNumerator / denominator).clamp(0.0, 1.0),
    );
  }

  Offset _rotatedOffset({
    required double dx,
    required double dy,
    required double angle,
  }) {
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);
    return Offset(dx * cosA - dy * sinA, dx * sinA + dy * cosA);
  }
}
