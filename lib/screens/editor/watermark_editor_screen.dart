import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import 'package:uuid/uuid.dart';
import '../../core/common/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/watermark_job.dart';
import '../../data/repositories/watermark_repository.dart';

class WatermarkEditorScreen extends StatefulWidget {
  const WatermarkEditorScreen({super.key});
  @override
  State<WatermarkEditorScreen> createState() => _WatermarkEditorScreenState();
}

class _WatermarkEditorScreenState extends State<WatermarkEditorScreen> {
  final _repo        = WatermarkRepository();
  final _repaintKey  = GlobalKey();
  final _textCtrl    = TextEditingController(text: 'DRAFT');

  File?   _pickedFile;
  bool    _processing = false;
  String? _error;

  WatermarkConfig _config = const WatermarkConfig(
    text:       'DRAFT',
    fontSize:   48,
    colorValue: 0x80808080,
    opacity:    0.5,
    rotation:   -45,
    position:   WatermarkPosition.center,
    tiled:      false,
  );

  static const _presets = [
    ('DRAFT',        0x80808080),
    ('CONFIDENTIAL', 0x80CC0000),
    ('SAMPLE',       0x800E7490),
    ('VOID',         0x80FF6600),
  ];

  static const _colorOptions = [
    ('Gray',  0x80808080),
    ('Red',   0x80CC0000),
    ('Cyan',  0x800E7490),
    ('Black', 0xCC000000),
    ('White', 0xCCFFFFFF),
  ];

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
    );
    if (result == null || result.files.single.path == null) return;
    setState(() {
      _pickedFile = File(result.files.single.path!);
      _error = null;
    });
  }

  Future<void> _applyAndSave() async {
    if (_pickedFile == null) return;
    setState(() { _processing = true; _error = null; });

    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not capture preview');

      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw Exception('Failed to encode image');

      final dir  = await getApplicationDocumentsDirectory();
      final name = 'wm_${const Uuid().v4()}.png';
      final out  = File('${dir.path}/$name');
      await out.writeAsBytes(bytes.buffer.asUint8List());

      if (!mounted) return;
      final appState = context.read<AppState>();
      await appState.recordWatermark();

      final job = WatermarkJob(
        id:           const Uuid().v4(),
        originalPath: _pickedFile!.path,
        outputPath:   out.path,
        fileType:     WatermarkFileType.image,
        config:       _config,
        createdAt:    DateTime.now(),
      );
      await _repo.insert(job);

      if (mounted) {
        _showSaveDialog(out);
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); });
    } finally {
      if (mounted) setState(() { _processing = false; });
    }
  }

  void _showSaveDialog(File out) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.circleCheck, size: 48, color: AppColors.success),
              const SizedBox(height: 12),
              Text('Watermark applied!',
                  style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      await Gal.putImage(out.path);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Saved to gallery')));
                      }
                    },
                    icon: const Icon(LucideIcons.download),
                    label: const Text('Save'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Share.shareXFiles([XFile(out.path)]);
                    },
                    icon: const Icon(LucideIcons.share2),
                    label: const Text('Share'),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () { Navigator.pop(context); context.pop(); },
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Alignment _positionToAlignment(WatermarkPosition p) {
    switch (p) {
      case WatermarkPosition.topLeft:      return Alignment.topLeft;
      case WatermarkPosition.topCenter:    return Alignment.topCenter;
      case WatermarkPosition.topRight:     return Alignment.topRight;
      case WatermarkPosition.middleLeft:   return Alignment.centerLeft;
      case WatermarkPosition.center:       return Alignment.center;
      case WatermarkPosition.middleRight:  return Alignment.centerRight;
      case WatermarkPosition.bottomLeft:   return Alignment.bottomLeft;
      case WatermarkPosition.bottomCenter: return Alignment.bottomCenter;
      case WatermarkPosition.bottomRight:  return Alignment.bottomRight;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add Watermark', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        actions: [
          if (_pickedFile != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(
                onPressed: _processing ? null : _applyAndSave,
                child: _processing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Apply'),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Preview area
            GestureDetector(
              onTap: _pickedFile == null ? _pickFile : null,
              child: Container(
                height: 220,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _pickedFile == null ? AppColors.accent.withValues(alpha: 0.3) : Colors.transparent,
                    style: BorderStyle.solid,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: _pickedFile == null
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(LucideIcons.imagePlus, size: 40, color: AppColors.accent),
                        const SizedBox(height: 12),
                        Text('Tap to pick an image',
                            style: GoogleFonts.inter(color: AppColors.accent, fontWeight: FontWeight.w500)),
                      ])
                    : RepaintBoundary(
                        key: _repaintKey,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(_pickedFile!, fit: BoxFit.contain),
                            if (_config.tiled)
                              _TiledWatermark(config: _config)
                            else
                              Align(
                                alignment: _positionToAlignment(_config.position),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Transform.rotate(
                                    angle: _config.rotation * 3.14159 / 180,
                                    child: Text(
                                      _config.text,
                                      style: GoogleFonts.inter(
                                        fontSize: _config.fontSize,
                                        fontWeight: FontWeight.w700,
                                        color: Color(_config.colorValue).withValues(alpha: _config.opacity),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ),

            if (_pickedFile != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(LucideIcons.imagePlus, size: 16),
                  label: const Text('Change image'),
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: GoogleFonts.inter(color: AppColors.error, fontSize: 13)),
            ],

            const SizedBox(height: 20),

            // Presets
            Text('Quick Presets',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _presets.map((p) => ChoiceChip(
                label: Text(p.$1, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12)),
                selected: _config.text == p.$1 && _config.colorValue == p.$2,
                onSelected: (_) => setState(() {
                  _config = _config.copyWith(text: p.$1, colorValue: p.$2);
                  _textCtrl.text = p.$1;
                }),
              )).toList(),
            ),

            const SizedBox(height: 20),

            // Text input
            Text('Watermark Text',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            TextField(
              controller: _textCtrl,
              decoration: InputDecoration(
                hintText: 'Enter watermark text',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _config = _config.copyWith(text: v)),
            ),

            const SizedBox(height: 20),

            // Font size
            _SliderRow(
              label: 'Size',
              value: _config.fontSize,
              min: 16, max: 120,
              onChanged: (v) => setState(() => _config = _config.copyWith(fontSize: v)),
              format: (v) => v.toInt().toString(),
            ),

            // Opacity
            _SliderRow(
              label: 'Opacity',
              value: _config.opacity,
              min: 0.1, max: 1.0,
              onChanged: (v) => setState(() => _config = _config.copyWith(opacity: v)),
              format: (v) => '${(v * 100).toInt()}%',
            ),

            // Rotation
            _SliderRow(
              label: 'Rotation',
              value: _config.rotation,
              min: -180, max: 180,
              onChanged: (v) => setState(() => _config = _config.copyWith(rotation: v)),
              format: (v) => '${v.toInt()}°',
            ),

            const SizedBox(height: 20),

            // Color
            Text('Color',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _colorOptions.map((c) {
                final selected = _config.colorValue == c.$2;
                return GestureDetector(
                  onTap: () => setState(() => _config = _config.copyWith(colorValue: c.$2)),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(c.$2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? AppColors.accent : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: selected ? const Icon(LucideIcons.check, size: 16, color: Colors.white) : null,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Position grid
            Text('Position',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            _PositionGrid(
              selected: _config.position,
              onChanged: (p) => setState(() => _config = _config.copyWith(position: p, tiled: false)),
            ),

            const SizedBox(height: 8),
            SwitchListTile(
              value: _config.tiled,
              onChanged: (v) => setState(() => _config = _config.copyWith(tiled: v)),
              title: Text('Tile across image', style: GoogleFonts.inter(fontSize: 14)),
              contentPadding: EdgeInsets.zero,
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

// ── Helpers ─────────────────────────────────────────────────────────────────

class _SliderRow extends StatelessWidget {
  final String label;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  final String Function(double) format;
  const _SliderRow({required this.label, required this.value, required this.min,
      required this.max, required this.onChanged, required this.format});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        SizedBox(
          width: 72,
          child: Text(label,
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min, max: max,
            activeColor: AppColors.accent,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(format(value),
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
              textAlign: TextAlign.end),
        ),
      ]),
    );
  }
}

class _PositionGrid extends StatelessWidget {
  final WatermarkPosition selected;
  final ValueChanged<WatermarkPosition> onChanged;
  const _PositionGrid({required this.selected, required this.onChanged});

  static const _positions = [
    WatermarkPosition.topLeft,    WatermarkPosition.topCenter,    WatermarkPosition.topRight,
    WatermarkPosition.middleLeft, WatermarkPosition.center,       WatermarkPosition.middleRight,
    WatermarkPosition.bottomLeft, WatermarkPosition.bottomCenter, WatermarkPosition.bottomRight,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: _positions.map((p) {
          final isSelected = p == selected;
          return GestureDetector(
            onTap: () => onChanged(p),
            child: Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(LucideIcons.dot,
                  size: 20,
                  color: isSelected ? Colors.white : AppColors.textSecondary),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TiledWatermark extends StatelessWidget {
  final WatermarkConfig config;
  const _TiledWatermark({required this.config});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;
      final tileW = config.fontSize * config.text.length * 0.6 + 40;
      final tileH = config.fontSize + 40;
      final cols  = (w / tileW).ceil() + 1;
      final rows  = (h / tileH).ceil() + 1;

      return Stack(
        children: [
          for (int r = 0; r < rows; r++)
            for (int c = 0; c < cols; c++)
              Positioned(
                left: c * tileW - tileW / 2,
                top:  r * tileH,
                child: Transform.rotate(
                  angle: config.rotation * 3.14159 / 180,
                  child: Text(
                    config.text,
                    style: GoogleFonts.inter(
                      fontSize: config.fontSize,
                      fontWeight: FontWeight.w700,
                      color: Color(config.colorValue).withValues(alpha: config.opacity),
                    ),
                  ),
                ),
              ),
        ],
      );
    });
  }
}
