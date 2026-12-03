import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:waste_app/domain/yolo_service_tflite.dart';
import 'package:waste_app/presentation/page/waste_detection/methods/models.dart';
import 'package:waste_app/presentation/page/waste_detection/methods/recomendation.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/zoomable_view.dart';
import 'package:waste_app/tflite/yolo_bounding_box.dart';

class WasteDetection extends StatefulWidget {
  const WasteDetection({super.key});

  @override
  State<WasteDetection> createState() => _WasteDetectionState();
}

/// One detected waste type with how many objects were found.
class _Group {
  _Group(this.label, this.items);
  final String label;
  final List<YOLOPrediction> items;

  int get count => items.length;
  double get avgScore =>
      items.fold<double>(0, (s, p) => s + p.score) / items.length;
}

class _WasteDetectionState extends State<WasteDetection> {
  // The service starts loading the model in its constructor.
  final YOLOService _yolo = YOLOService();
  final ImagePicker _picker = ImagePicker();

  File? _image;
  Size? _imageSize;
  List<YOLOPrediction>? _predictions; // null = not analysed yet
  bool _busy = false;
  String? _error;

  bool get _hasResults => _predictions != null && _predictions!.isNotEmpty;

  Future<void> _run(ImageSource source) async {
    final XFile? picked;
    try {
      picked = await _picker.pickImage(source: source);
    } catch (_) {
      _snack(source == ImageSource.camera
          ? 'Kamera tidak dapat dibuka. Periksa izin kamera.'
          : 'Galeri tidak dapat dibuka. Periksa izin penyimpanan.');
      return;
    }
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    setState(() {
      _image = file;
      _imageSize = null;
      _predictions = null;
      _error = null;
      _busy = true;
    });

    try {
      final size = await _decodeSize(file);
      if (mounted) setState(() => _imageSize = size);
      // Let the "analysing" overlay paint before the model blocks the UI.
      await WidgetsBinding.instance.endOfFrame;
      final predictions = await _yolo.detectTrash(file);
      if (!mounted) return;
      setState(() {
        _predictions = predictions;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Foto tidak dapat dianalisis. Coba gunakan foto lain.';
      });
    }
  }

  Future<Size> _decodeSize(File file) async {
    final codec = await ui.instantiateImageCodec(await file.readAsBytes());
    final frame = await codec.getNextFrame();
    final size =
        Size(frame.image.width.toDouble(), frame.image.height.toDouble());
    frame.image.dispose();
    codec.dispose();
    return size;
  }

  void _reset() {
    setState(() {
      _image = null;
      _imageSize = null;
      _predictions = null;
      _error = null;
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: AppText.body.copyWith(color: Colors.white)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ));
  }

  void _openRecommendations() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecomendationScreen(
          recommendations:
              Models.fromLabels(_predictions!.map((p) => p.label).toList()),
        ),
      ),
    );
  }

  List<_Group> get _groups {
    final map = <String, List<YOLOPrediction>>{};
    for (final p in _predictions ?? const <YOLOPrediction>[]) {
      map.putIfAbsent(p.label, () => []).add(p);
    }
    return map.entries.map((e) => _Group(e.key, e.value)).toList()
      ..sort((a, b) => b.count.compareTo(a.count));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        titleSpacing: 0,
        title: const Text('Deteksi Sampah', style: AppText.title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(
            _hasResults
                ? 'Ketuk foto untuk memperbesar.'
                : 'Foto sampah, lalu AI akan mengenali jenis dan jumlahnya.',
            style: AppText.body
                .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 16),
          _PhotoPanel(
            image: _image,
            imageSize: _imageSize,
            predictions: _predictions ?? const [],
            busy: _busy,
            onTap: _image == null || _busy
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ZoomableImageView(imageFile: _image!),
                      ),
                    ),
          ),
          const SizedBox(height: 24),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: _below(),
          ),
        ],
      ),
      bottomNavigationBar: _BottomActions(
        busy: _busy,
        hasResults: _hasResults,
        onCamera: () => _run(ImageSource.camera),
        onGallery: () => _run(ImageSource.gallery),
        onRetry: _reset,
        onRecommend: _openRecommendations,
      ),
    );
  }

  Widget _below() {
    if (_busy) return const SizedBox.shrink(key: ValueKey('busy'));
    if (_error != null) {
      return _Notice(
        key: const ValueKey('error'),
        icon: Icons.error_outline_rounded,
        color: AppColors.errorDark,
        title: 'Terjadi kesalahan',
        message: _error!,
      );
    }
    if (_predictions == null) return const _Tips(key: ValueKey('tips'));
    if (_predictions!.isEmpty) {
      return const _Notice(
        key: ValueKey('none'),
        icon: Icons.search_off_rounded,
        color: AppColors.brandDark,
        title: 'Tidak ada sampah terdeteksi',
        message:
            'Coba foto lebih dekat, dengan cahaya yang cukup dan objek terlihat utuh.',
      );
    }
    return _Results(key: const ValueKey('results'), groups: _groups);
  }
}

// ===========================================================================
// Photo panel
// ===========================================================================
class _PhotoPanel extends StatelessWidget {
  const _PhotoPanel({
    required this.image,
    required this.imageSize,
    required this.predictions,
    required this.busy,
    required this.onTap,
  });

  final File? image;
  final Size? imageSize;
  final List<YOLOPrediction> predictions;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (image == null) return const _EmptyPhoto();

    // Exact photo proportions; very tall photos are capped in height and
    // narrowed instead of distorted.
    final aspect =
        imageSize == null ? 1.0 : imageSize!.width / imageSize!.height;

    return GestureDetector(
      onTap: onTap,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 440),
          child: AspectRatio(
            aspectRatio: aspect,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandDark.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, c) => Stack(
                  fit: StackFit.expand,
                  children: [
                    // Fill: boxes are in the model's stretched 640×640 space,
                    // so the photo is stretched to the same frame.
                    Image.file(image!, fit: BoxFit.fill),
                    if (imageSize != null && predictions.isNotEmpty)
                      CustomPaint(
                        painter: BoundingBoxPainter(
                            predictions, imageSize!, c.biggest),
                      ),
                    if (busy) const _Analysing(),
                    if (!busy)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.ink.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.zoom_out_map_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Analysing extends StatelessWidget {
  const _Analysing();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.55),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                  strokeWidth: 3, color: AppColors.cream),
            ),
            const SizedBox(height: 16),
            Text('Menganalisis foto…',
                style: AppText.body.copyWith(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class _EmptyPhoto extends StatelessWidget {
  const _EmptyPhoto();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.brand.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.brand.withValues(alpha: 0.32)),
        ),
        child: Stack(
          children: [
            // Viewfinder corners.
            for (final a in const [
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ])
              Align(
                alignment: a,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _Corner(alignment: a),
                ),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.brandDark.withValues(alpha: 0.12),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.photo_camera_outlined,
                        color: AppColors.brandDark, size: 32),
                  ),
                  const SizedBox(height: 16),
                  const Text('Belum ada foto', style: AppText.body),
                  Text(
                    'Ambil foto atau pilih dari galeri',
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.alignment});
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: AppColors.brandDark, width: 3);
    final top = alignment.y < 0;
    final left = alignment.x < 0;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        border: Border(
          top: top ? side : BorderSide.none,
          bottom: top ? BorderSide.none : side,
          left: left ? side : BorderSide.none,
          right: left ? BorderSide.none : side,
        ),
        borderRadius: BorderRadius.only(
          topLeft: top && left ? const Radius.circular(12) : Radius.zero,
          topRight: top && !left ? const Radius.circular(12) : Radius.zero,
          bottomLeft: !top && left ? const Radius.circular(12) : Radius.zero,
          bottomRight: !top && !left ? const Radius.circular(12) : Radius.zero,
        ),
      ),
    );
  }
}

// ===========================================================================
// Below-photo content
// ===========================================================================
class _Tips extends StatelessWidget {
  const _Tips({super.key});

  @override
  Widget build(BuildContext context) {
    const tips = [
      (Icons.wb_sunny_outlined, 'Cahaya cukup terang'),
      (Icons.center_focus_strong_outlined, 'Objek terlihat utuh dan fokus'),
      (Icons.grid_view_rounded, 'Beri jarak antar sampah'),
    ];
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tips foto terbaik', style: AppText.body),
          const SizedBox(height: 16),
          for (final (icon, text) in tips) ...[
            Row(
              children: [
                _IconTile(icon: icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(text,
                      style: AppText.body.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.8))),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          Text(
            'Dapat mengenali ${classNames.length} jenis sampah, seperti '
            'botol plastik, kardus, kaleng, dan galon.',
            style: AppText.caption
                .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
          ),
        ],
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({super.key, required this.groups});
  final List<_Group> groups;

  @override
  Widget build(BuildContext context) {
    final total = groups.fold<int>(0, (s, g) => s + g.count);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Peak moment: a clear, celebratory confirmation.
        Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, s, child) => Transform.scale(scale: s, child: child),
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.brandDark,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
                child: Text('Deteksi selesai', style: AppText.title)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _Stat(value: '$total', label: 'objek terdeteksi')),
            const SizedBox(width: 12),
            Expanded(
                child: _Stat(value: '${groups.length}', label: 'jenis sampah')),
          ],
        ),
        const SizedBox(height: 16),
        _CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < groups.length; i++) ...[
                if (i > 0)
                  Divider(
                      height: 1,
                      indent: 56,
                      color: AppColors.ink.withValues(alpha: 0.06)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      _IconTile(icon: _iconFor(groups[i].label)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(groups[i].label, style: AppText.body),
                            Text(
                              'Keyakinan ${(groups[i].avgScore * 100).round()}%',
                              style: AppText.caption.copyWith(
                                  color: AppColors.ink.withValues(alpha: 0.6)),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '×${groups[i].count}',
                        style: AppText.title
                            .copyWith(fontFeatures: AppText.tabular),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static IconData _iconFor(String label) {
    final l = label.toLowerCase();
    if (l.contains('galon')) return Icons.water_drop_outlined;
    if (l.contains('botol')) return Icons.local_drink_outlined;
    if (l.contains('gelas')) return Icons.local_cafe_outlined;
    if (l.contains('kaca')) return Icons.wine_bar_outlined;
    if (l.contains('kardus')) return Icons.inventory_2_outlined;
    if (l.contains('koran') || l.contains('kertas')) {
      return Icons.newspaper_outlined;
    }
    if (l.contains('kantong') || l.contains('kemasan')) {
      return Icons.shopping_bag_outlined;
    }
    return Icons.recycling_rounded;
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: AppText.display.copyWith(color: AppColors.brandDark)),
          Text(label,
              style: AppText.caption
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.7))),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return _CardBox(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.body),
                const SizedBox(height: 4),
                Text(message,
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox(
      {required this.child, this.padding = const EdgeInsets.all(24)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppColors.brandDark, size: 20),
    );
  }
}

// ===========================================================================
// Bottom actions (thumb zone)
// ===========================================================================
class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.busy,
    required this.hasResults,
    required this.onCamera,
    required this.onGallery,
    required this.onRetry,
    required this.onRecommend,
  });

  final bool busy;
  final bool hasResults;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onRetry;
  final VoidCallback onRecommend;

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

    Widget secondary(IconData icon, String label, VoidCallback onTap) =>
        OutlinedButton.icon(
          onPressed: busy ? null : onTap,
          icon: Icon(icon, size: 20),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.brandDark,
            backgroundColor: AppColors.brand.withValues(alpha: 0.08),
            side: BorderSide(color: AppColors.brand.withValues(alpha: 0.24)),
            textStyle: AppText.body,
            shape: shape,
          ),
        );

    Widget primary(IconData icon, String label, VoidCallback onTap) =>
        FilledButton.icon(
          onPressed: busy ? null : onTap,
          icon: Icon(icon, size: 20),
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brandDark,
            foregroundColor: Colors.white,
            textStyle: AppText.body,
            shape: shape,
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 52,
            child: Row(
              children: hasResults
                  ? [
                      Expanded(
                          flex: 2,
                          child: secondary(
                              Icons.refresh_rounded, 'Ulangi', onRetry)),
                      const SizedBox(width: 12),
                      Expanded(
                          flex: 3,
                          child: primary(Icons.lightbulb_outline_rounded,
                              'Rekomendasi', onRecommend)),
                    ]
                  : [
                      Expanded(
                          flex: 2,
                          child: secondary(Icons.photo_library_outlined,
                              'Galeri', onGallery)),
                      const SizedBox(width: 12),
                      Expanded(
                          flex: 3,
                          child: primary(Icons.photo_camera_outlined,
                              'Ambil foto', onCamera)),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
