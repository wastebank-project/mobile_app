import 'package:flutter/material.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';

/// One destination in [BottomNavbar].
class BottomNavbarItem extends StatelessWidget {
  const BottomNavbarItem({
    super.key,
    required this.isSelected,
    required this.title,
    required this.icon,
    required this.selectedIcon,
    required this.onTap,
  });

  final bool isSelected;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        isSelected ? AppColors.brandDark : AppColors.ink.withValues(alpha: 0.5);
    return Semantics(
      button: true,
      selected: isSelected,
      label: title,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Pill indicator grows behind the selected icon.
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: isSelected ? 56 : 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.brand.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(isSelected ? selectedIcon : icon,
                    color: color, size: 24),
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: AppText.caption.copyWith(
                  color: color,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
                child: Text(title, maxLines: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
