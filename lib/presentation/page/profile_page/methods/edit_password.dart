import 'package:flutter/material.dart';
import 'package:waste_app/domain/authentication.dart';
import 'package:waste_app/presentation/page/login_page/login_screen.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';

class EditPassword extends StatefulWidget {
  const EditPassword({
    super.key,
    this.currentPassword = '',
    this.newPassword = '',
    this.confirmNewPassword = '',
  });

  final String currentPassword;
  final String newPassword;
  final String confirmNewPassword;

  @override
  State<EditPassword> createState() => _EditPasswordState();
}

/// Simple guidance rules shown as a live checklist.
class _Rule {
  const _Rule(this.label, this.test);
  final String label;
  final bool Function(String) test;
}

final _rules = <_Rule>[
  _Rule('Minimal 8 karakter', (p) => p.length >= 8),
  _Rule('Mengandung angka', (p) => RegExp(r'\d').hasMatch(p)),
  _Rule('Huruf besar dan kecil',
      (p) => RegExp(r'[a-z]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p)),
];

class _EditPasswordState extends State<EditPassword> {
  final _formKey = GlobalKey<FormState>();
  late final _current = TextEditingController(text: widget.currentPassword);
  late final _new = TextEditingController(text: widget.newPassword);
  late final _confirm = TextEditingController(text: widget.confirmNewPassword);

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final auth = Authentication();
      await auth.updateUserPassword(_current.text, _new.text, _confirm.text);
      await auth.logoutUser();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Password diperbarui. Silakan masuk kembali.',
            style: AppText.body.copyWith(color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.brandDark,
      ));
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      final detail = e.toString().replaceFirst('Exception:', '').trim();
      setState(() {
        _saving = false;
        _error = detail.isEmpty || detail.length > 160
            ? 'Password gagal diubah. Periksa password lama lalu coba lagi.'
            : detail;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Ubah Password'),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              Text(
                'Gunakan password yang kuat dan berbeda dari password lama.',
                style: AppText.body
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
              ),
              const SizedBox(height: 24),
              AppCard(
                padding: const EdgeInsets.all(24),
                child: AppPasswordField(
                  label: 'Password lama',
                  controller: _current,
                  hint: 'Masukkan password saat ini',
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.password],
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Password lama wajib diisi'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppPasswordField(
                      label: 'Password baru',
                      controller: _new,
                      hint: 'Buat password baru',
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final t = v ?? '';
                        if (t.isEmpty) return 'Password baru wajib diisi';
                        if (t.length < 8) return 'Minimal 8 karakter';
                        if (t == _current.text) {
                          return 'Harus berbeda dari password lama';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _StrengthMeter(password: _new.text),
                    const SizedBox(height: 16),
                    AppPasswordField(
                      label: 'Konfirmasi password baru',
                      controller: _confirm,
                      hint: 'Ulangi password baru',
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: (_) => setState(() {}),
                      validator: (v) => v != _new.text
                          ? 'Konfirmasi password tidak sama'
                          : null,
                    ),
                    if (_confirm.text.isNotEmpty &&
                        _confirm.text == _new.text) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: AppColors.brandDark),
                          const SizedBox(width: 8),
                          Text('Password cocok',
                              style: AppText.caption
                                  .copyWith(color: AppColors.brandDark)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const AppInfoNote(
                icon: Icons.login_rounded,
                message:
                    'Setelah password diubah, kamu akan keluar dan perlu masuk '
                    'kembali dengan password baru.',
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                AppErrorBanner(message: _error!),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        child: FilledButton(
          onPressed: _saving ? null : _save,
          style: appPrimaryButton(),
          child:
              _saving ? const AppButtonSpinner() : const Text('Ubah password'),
        ),
      ),
    );
  }
}

/// Three-segment strength bar plus a live checklist.
class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter({required this.password});
  final String password;

  @override
  Widget build(BuildContext context) {
    final passed = _rules.where((r) => r.test(password)).length;
    final (label, color) = switch (passed) {
      0 => ('', AppColors.ink.withValues(alpha: 0.12)),
      1 => ('Lemah', AppColors.errorDark),
      2 => ('Sedang', const Color(0xff975A16)),
      _ => ('Kuat', AppColors.brandDark),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < passed
                        ? color
                        : AppColors.ink.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
            if (label.isNotEmpty) ...[
              const SizedBox(width: 12),
              Text(label,
                  style: AppText.caption
                      .copyWith(color: color, fontWeight: FontWeight.w700)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        for (final r in _rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Icon(
                  r.test(password)
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 16,
                  color: r.test(password)
                      ? AppColors.brandDark
                      : AppColors.ink.withValues(alpha: 0.3),
                ),
                const SizedBox(width: 8),
                Text(
                  r.label,
                  style: AppText.caption.copyWith(
                    color: r.test(password)
                        ? AppColors.ink.withValues(alpha: 0.8)
                        : AppColors.ink.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
