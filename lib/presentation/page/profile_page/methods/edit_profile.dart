import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:waste_app/domain/authentication.dart';
import 'package:waste_app/presentation/page/login_page/login_screen.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';

class EditProfile extends StatefulWidget {
  const EditProfile({
    super.key,
    required this.username,
    required this.email,
  });

  final String username;
  final String email;

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _username =
      TextEditingController(text: widget.username);
  late final TextEditingController _email =
      TextEditingController(text: widget.email);

  bool _saving = false;
  String? _error;

  bool get _changed =>
      _username.text.trim() != widget.username.trim() ||
      _email.text.trim() != widget.email.trim();

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final auth = Authentication();
      await auth.updateUserProfile(_email.text.trim(), _username.text.trim());
      // The session is tied to the old profile, so sign in again.
      await auth.logoutUser();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Profil diperbarui. Silakan masuk kembali.',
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
            ? 'Profil gagal diperbarui. Coba lagi.'
            : detail;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Edit Profil'),
      body: Form(
        key: _formKey,
        onChanged: () => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            // Live preview of how the profile will look.
            Center(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _username,
                builder: (_, v, __) => Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.brand.withValues(alpha: 0.32),
                            width: 2),
                      ),
                      child: AppAvatar(
                          name: v.text.trim().isEmpty ? '?' : v.text, size: 80),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      v.text.trim().isEmpty ? 'Nama pengguna' : v.text.trim(),
                      textAlign: TextAlign.center,
                      style: AppText.title,
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _email,
                      builder: (_, e, __) => Text(
                        e.text.trim(),
                        style: AppText.caption.copyWith(
                            color: AppColors.ink.withValues(alpha: 0.6)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  AppTextField(
                    label: 'Nama pengguna',
                    controller: _username,
                    hint: 'Nama pengguna',
                    icon: Icons.person_outline_rounded,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    inputFormatters: [LengthLimitingTextInputFormatter(40)],
                    validator: (v) => (v == null || v.trim().length < 3)
                        ? 'Nama pengguna minimal 3 karakter'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Email',
                    controller: _email,
                    hint: 'nama@email.com',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    validator: (v) {
                      final t = v?.trim() ?? '';
                      if (t.isEmpty) return 'Email wajib diisi';
                      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)
                          ? null
                          : 'Format email tidak valid';
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AppInfoNote(
              icon: Icons.login_rounded,
              message:
                  'Setelah menyimpan, kamu akan keluar dan perlu masuk kembali '
                  'dengan data yang baru.',
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              AppErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        child: FilledButton(
          // Only enabled once something actually changed.
          onPressed: _saving || !_changed ? null : _save,
          style: appPrimaryButton(),
          child: _saving
              ? const AppButtonSpinner()
              : Text(_changed ? 'Simpan perubahan' : 'Belum ada perubahan'),
        ),
      ),
    );
  }
}
