import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';

/// Shared building blocks for redesigned screens.

/// White rounded card with a soft, brand-tinted shadow.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: borderColor ?? AppColors.brand.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// 40×40 tinted square holding an icon.
class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.icon,
    this.color = AppColors.brandDark,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: color, size: size / 2),
    );
  }
}

/// Initials avatar for a person.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.size = 40});
  final String name;
  final double size;

  static String initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.cream,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials(name),
        style: (size >= 56 ? AppText.title : AppText.caption).copyWith(
          color: AppColors.brandDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Labelled form field: label above, filled white input, clear focus and
/// error states.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.icon,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.maxLines = 1,
    this.textInputAction,
    this.suffixText,
    this.onChanged,
    this.helper,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final IconData? icon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final int maxLines;
  final TextInputAction? textInputAction;
  final String? suffixText;
  final ValueChanged<String>? onChanged;
  final String? helper;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppText.caption
                .copyWith(color: AppColors.ink.withValues(alpha: 0.7))),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          maxLines: maxLines,
          minLines: 1,
          textInputAction: textInputAction,
          onChanged: onChanged,
          textCapitalization: textCapitalization,
          autofillHints: autofillHints,
          style: AppText.body,
          cursorColor: AppColors.brandDark,
          decoration: appInputDecoration(
            hint: hint,
            icon: icon,
            suffixText: suffixText,
            helper: helper,
          ),
        ),
      ],
    );
  }
}

InputDecoration appInputDecoration({
  String? hint,
  IconData? icon,
  String? suffixText,
  String? helper,
  Widget? suffixIcon,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle:
        AppText.body.copyWith(color: AppColors.ink.withValues(alpha: 0.4)),
    helperText: helper,
    helperStyle:
        AppText.caption.copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
    errorStyle: AppText.caption.copyWith(color: AppColors.errorDark),
    prefixIcon: icon == null
        ? null
        : Icon(icon, color: AppColors.ink.withValues(alpha: 0.5), size: 20),
    suffixText: suffixText,
    suffixStyle:
        AppText.body.copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: border(AppColors.ink.withValues(alpha: 0.12)),
    focusedBorder: border(AppColors.brandDark, 2),
    errorBorder: border(AppColors.errorDark),
    focusedErrorBorder: border(AppColors.errorDark, 2),
  );
}

ButtonStyle appPrimaryButton({Color color = AppColors.brandDark}) =>
    FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      disabledBackgroundColor: color.withValues(alpha: 0.4),
      disabledForegroundColor: Colors.white,
      textStyle: AppText.body.copyWith(fontWeight: FontWeight.w700),
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );

ButtonStyle appSecondaryButton() => OutlinedButton.styleFrom(
      foregroundColor: AppColors.brandDark,
      backgroundColor: AppColors.brand.withValues(alpha: 0.08),
      side: BorderSide(color: AppColors.brand.withValues(alpha: 0.24)),
      textStyle: AppText.body,
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );

/// White bar pinned to the bottom (thumb zone) holding the main actions.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: child,
        ),
      ),
    );
  }
}

/// Spinner sized for a button label.
class AppButtonSpinner extends StatelessWidget {
  const AppButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      );
}

/// Loading placeholder block.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton(
      {super.key, this.width, required this.height, this.radius = 8});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.ink.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

/// Empty / error state with guidance and one action.
class AppStateMessage extends StatelessWidget {
  const AppStateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.color = AppColors.brandDark,
    this.cta,
    this.onCta,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String? cta;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppText.caption
                .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
          ),
          if (cta != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onCta,
              style: appPrimaryButton().copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
                padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 24)),
              ),
              child: Text(cta!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Inline error banner for form submissions.
class AppErrorBanner extends StatelessWidget {
  const AppErrorBanner({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.errorDark, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message,
                style: AppText.caption.copyWith(color: AppColors.errorDark)),
          ),
        ],
      ),
    );
  }
}

/// Standard app bar for pushed screens.
AppBar appBar(String title, {List<Widget>? actions}) => AppBar(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      titleSpacing: 0,
      title: Text(title, style: AppText.title),
      actions: actions,
    );

/// Bottom-sheet scaffold: handle, title, content.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext) builder,
  bool tall = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final media = MediaQuery.of(ctx);
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: media.size.height * (tall ? 0.85 : 0.7),
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.ink.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                  child: Text(title, style: AppText.title),
                ),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Labelled password field with a show/hide toggle.
class AppPasswordField extends StatefulWidget {
  const AppPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.onChanged,
    this.textInputAction,
    this.autofillHints,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: AppText.caption
                .copyWith(color: AppColors.ink.withValues(alpha: 0.7))),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          obscureText: !_visible,
          enableSuggestions: false,
          autocorrect: false,
          validator: widget.validator,
          onChanged: widget.onChanged,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          style: AppText.body,
          cursorColor: AppColors.brandDark,
          decoration: appInputDecoration(
            hint: widget.hint,
            icon: Icons.lock_outline_rounded,
            suffixIcon: IconButton(
              tooltip: _visible ? 'Sembunyikan password' : 'Tampilkan password',
              onPressed: () => setState(() => _visible = !_visible),
              icon: Icon(
                _visible
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.ink.withValues(alpha: 0.5),
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Neutral info note (e.g. "you will need to sign in again").
class AppInfoNote extends StatelessWidget {
  const AppInfoNote({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cream.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brandDark, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message,
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.8))),
          ),
        ],
      ),
    );
  }
}

/// Groups digits with dots while typing rupiah amounts (50000 → 50.000).
class AppThousandsFormatter extends TextInputFormatter {
  const AppThousandsFormatter({this.maxDigits = 12});
  final int maxDigits;

  static final _group = NumberFormat('#,##0', 'id_ID');
  static final _nonDigit = RegExp(r'\D');

  /// Reads a formatted amount back as a number; null when empty.
  static int? parse(String text) =>
      int.tryParse(text.replaceAll(_nonDigit, ''));

  /// Formats [value] the same way the field does.
  static String format(num value) => _group.format(value);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(_nonDigit, '');
    if (digits.isEmpty) return TextEditingValue.empty;
    if (digits.length > maxDigits) return oldValue;
    final text = _group.format(int.parse(digits));

    // Keep the caret in front of the same digit it was in front of.
    final end = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsAfter =
        newValue.text.substring(end).replaceAll(_nonDigit, '').length;
    var pos = text.length;
    for (var seen = 0; pos > 0 && seen < digitsAfter;) {
      pos--;
      if (!_nonDigit.hasMatch(text[pos])) seen++;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: pos),
    );
  }
}

/// Confirmation bottom sheet: optional message, summary rows, note and a
/// Batal / confirm button pair. Resolves to true only when confirmed.
///
/// The row whose label equals [emphasize] is shown larger in brand green
/// (e.g. the amount).
Future<bool> showAppConfirmSheet(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? message,
  List<(String, String)> rows = const [],
  String? emphasize,
  String? note,
  Color confirmColor = AppColors.brandDark,
}) async {
  final ok = await showAppSheet<bool>(
    context,
    title: title,
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (message != null) ...[
            Text(message,
                style: AppText.body
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
            const SizedBox(height: 16),
          ],
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(rows[i].$1,
                    style: AppText.body
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.right,
                    style: (rows[i].$1 == emphasize
                            ? AppText.title.copyWith(color: AppColors.brandDark)
                            : AppText.body
                                .copyWith(fontWeight: FontWeight.w700))
                        .copyWith(fontFeatures: AppText.tabular),
                  ),
                ),
              ],
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 24),
            AppInfoNote(message: note),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: appSecondaryButton(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: appPrimaryButton(color: confirmColor),
                  child: Text(confirmLabel,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}

/// Tappable suggestion chip (quick amounts, note ideas).
class AppPill extends StatelessWidget {
  const AppPill({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? AppColors.ink.withValues(alpha: 0.3)
        : selected
            ? Colors.white
            : AppColors.brandDark;
    return Material(
      color: selected ? AppColors.brandDark : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? AppColors.brandDark
              : enabled
                  ? AppColors.brand.withValues(alpha: 0.4)
                  : AppColors.ink.withValues(alpha: 0.08),
        ),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: AppText.caption.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppText.tabular)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bold section label above a card.
class AppSectionLabel extends StatelessWidget {
  const AppSectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.body.copyWith(fontWeight: FontWeight.w700));
}
