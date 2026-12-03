import 'package:flutter/material.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';

/// Peak/end moment after a completed task: animated badge, a summary of
/// what was saved, and a clear next step.
class SuccessScreen extends StatelessWidget {
  const SuccessScreen({
    super.key,
    required this.title,
    required this.message,
    this.highlight,
    this.highlightLabel,
    this.rows = const [],
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;

  /// Big headline value, e.g. the deposit total.
  final String? highlight;
  final String? highlightLabel;

  /// Summary rows (label, value).
  final List<(String, String)> rows;

  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            const Center(child: _Badge()),
            const SizedBox(height: 24),
            Text(title, textAlign: TextAlign.center, style: AppText.title),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
            ),
            if (highlight != null || rows.isNotEmpty) ...[
              const SizedBox(height: 32),
              AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (highlight != null) ...[
                      if (highlightLabel != null)
                        Text(highlightLabel!,
                            style: AppText.caption.copyWith(
                                color: AppColors.ink.withValues(alpha: 0.6))),
                      Text(highlight!,
                          style: AppText.display
                              .copyWith(color: AppColors.brandDark)),
                      if (rows.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Divider(
                            height: 1,
                            color: AppColors.ink.withValues(alpha: 0.06)),
                        const SizedBox(height: 16),
                      ],
                    ],
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rows[i].$1,
                              style: AppText.body.copyWith(
                                  color: AppColors.ink.withValues(alpha: 0.6))),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              rows[i].$2,
                              textAlign: TextAlign.right,
                              style: AppText.body
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        child: Row(
          children: [
            if (secondaryLabel != null) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: onSecondary,
                  style: appSecondaryButton(),
                  child: Text(secondaryLabel!,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton(
                onPressed: onPrimary,
                style: appPrimaryButton(),
                child: Text(primaryLabel,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 800),
      curve: Curves.elasticOut,
      builder: (_, t, child) => Transform.scale(scale: t, child: child),
      child: Container(
        width: 112,
        height: 112,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.brand.withValues(alpha: 0.16),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.brandMid, AppColors.brandDark],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.brandDark.withValues(alpha: 0.32),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 44),
        ),
      ),
    );
  }
}
