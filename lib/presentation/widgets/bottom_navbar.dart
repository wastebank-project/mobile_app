import 'package:flutter/material.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/bottom_navbar_item.dart';

/// Floating bottom bar: two destinations on each side of a raised centre
/// scan button.
class BottomNavbar extends StatelessWidget {
  const BottomNavbar({
    super.key,
    required this.items,
    required this.onScan,
  }) : assert(items.length == 4, 'Expects 2 items on each side of scan');

  final List<BottomNavbarItem> items;
  final VoidCallback onScan;

  /// Height of the bar itself, excluding the bottom safe-area inset.
  static const height = 72.0;

  /// Space a page should leave at the bottom so content clears the bar.
  static double clearance(BuildContext context) =>
      height + 32 + MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: height + bottomInset + 24, // room for the raised button
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              height: height + bottomInset,
              padding: EdgeInsets.only(bottom: bottomInset),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandDark.withValues(alpha: 0.10),
                    blurRadius: 32,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(child: items[0]),
                  Expanded(child: items[1]),
                  const SizedBox(width: 88), // scan button slot
                  Expanded(child: items[2]),
                  Expanded(child: items[3]),
                ],
              ),
            ),
            Positioned(
              top: 0,
              child: _ScanButton(onTap: onScan),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanButton extends StatefulWidget {
  const _ScanButton({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_ScanButton> createState() => _ScanButtonState();
}

class _ScanButtonState extends State<_ScanButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Deteksi sampah',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: _pressed ? 0.92 : 1,
              duration: const Duration(milliseconds: 120),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.brandMid, AppColors.brandDark],
                  ),
                  // White ring separates the button from the bar edge.
                  border: Border.all(color: AppColors.surface, width: 4),
                  boxShadow: [
                    // Tinted glow instead of a grey drop shadow.
                    BoxShadow(
                      color: AppColors.brandDark.withValues(alpha: 0.32),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.qr_code_scanner_rounded,
                    color: Colors.white, size: 28),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Deteksi',
              style: AppText.caption
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.5)),
            ),
          ],
        ),
      ),
    );
  }
}
