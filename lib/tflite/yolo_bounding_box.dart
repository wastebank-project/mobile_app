import 'package:flutter/material.dart';
import 'package:waste_app/domain/yolo_service_tflite.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';

/// Draws detection boxes over the photo.
///
/// Every box carries a text label, so identity never depends on colour: all
/// boxes share one high-visibility brand style that reads on any photo.
class BoundingBoxPainter extends CustomPainter {
  BoundingBoxPainter(this.predictions, this.imageSize, this.displaySize);

  final List<YOLOPrediction> predictions;
  final Size imageSize;
  final Size displaySize;

  static const _modelInput = 640.0; // YOLO input is a 640×640 resize

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / _modelInput;
    final scaleY = size.height / _modelInput;

    final halo = Paint()
      ..color = AppColors.brandDark.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final stroke = Paint()
      ..color = AppColors.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final chipFill = Paint()..color = AppColors.brandDark;

    final rects = [
      for (final p in predictions)
        Rect.fromLTWH(
          p.boundingBox[0] * scaleX,
          p.boundingBox[1] * scaleY,
          p.boundingBox[2] * scaleX,
          p.boundingBox[3] * scaleY,
        ),
    ];

    // Boxes first, so label chips always sit on top of every outline.
    for (final rect in rects) {
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
      canvas.drawRRect(rrect, halo);
      canvas.drawRRect(rrect, stroke);
    }

    final placed = <Rect>[];
    for (var i = 0; i < predictions.length; i++) {
      final p = predictions[i];
      final rect = rects[i];
      final tp = TextPainter(
        text: TextSpan(
          text: '${p.label} ${(p.score * 100).round()}%',
          style: AppText.caption.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: size.width - 16);

      final w = tp.width + 16;
      final h = tp.height + 8;
      final x = rect.left.clamp(0.0, (size.width - w).clamp(0.0, size.width));

      // Candidates: above the box, inside its top, then stepping down
      // inside the box until the chip no longer covers another label.
      final candidates = <double>[
        rect.top - h - 4,
        rect.top + 4,
        for (var k = 1; k <= 4; k++) rect.top + 4 + k * (h + 4),
      ];
      var chip =
          Rect.fromLTWH(x, (rect.top + 4).clamp(0.0, size.height - h), w, h);
      for (final y in candidates) {
        if (y < 0 || y + h > size.height) continue;
        final r = Rect.fromLTWH(x, y, w, h);
        if (!placed.any((o) => o.overlaps(r))) {
          chip = r;
          break;
        }
      }
      placed.add(chip);

      canvas.drawRRect(
        RRect.fromRectAndRadius(chip, const Radius.circular(8)),
        chipFill,
      );
      tp.paint(canvas, Offset(chip.left + 8, chip.top + 4));
    }
  }

  @override
  bool shouldRepaint(covariant BoundingBoxPainter old) =>
      old.predictions != predictions || old.displaySize != displaySize;
}
