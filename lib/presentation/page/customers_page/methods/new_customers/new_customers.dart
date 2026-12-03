import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:waste_app/domain/customers.dart';
import 'package:waste_app/presentation/page/saving_page/methods/saving/saving_waste.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';
import 'package:waste_app/presentation/widgets/success_screen.dart';

class NewCustomerScreen extends StatefulWidget {
  const NewCustomerScreen({super.key, this.returnName = false});

  /// When true (opened from another flow, e.g. the deposit form), the screen
  /// pops with the new customer's name instead of showing the success page.
  final bool returnName;

  @override
  State<NewCustomerScreen> createState() => _NewCustomerScreenState();
}

class _NewCustomerScreenState extends State<NewCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    final name = _name.text.trim();
    setState(() => _submitting = true);
    try {
      await Customer().registerCustomer(
        name,
        _email.text.trim(),
        _address.text.trim(),
        _phone.text.trim(),
      );
      if (!mounted) return;
      if (widget.returnName) {
        Navigator.pop(context, name);
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => SuccessScreen(
            title: 'Nasabah terdaftar!',
            message: '$name sekarang bisa mulai menabung sampah.',
            rows: [
              ('Nama', name),
              if (_phone.text.trim().isNotEmpty)
                ('Telepon', _phone.text.trim()),
              if (_email.text.trim().isNotEmpty) ('Email', _email.text.trim()),
            ],
            primaryLabel: 'Tabung sampah',
            onPrimary: () => Navigator.pushReplacement(
              ctx,
              MaterialPageRoute(
                builder: (_) => SavingWasteScreen(initialCustomer: name),
              ),
            ),
            secondaryLabel: 'Selesai',
            onSecondary: () => Navigator.pop(ctx),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final detail = e.toString().replaceFirst('Exception:', '').trim();
      setState(() {
        _submitting = false;
        _error = detail.isEmpty || detail.length > 160
            ? 'Pendaftaran gagal. Periksa data lalu coba lagi.'
            : detail;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Nasabah Baru'),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              Text(
                'Lengkapi data nasabah. Nama dan nomor telepon wajib diisi.',
                style: AppText.body
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
              ),
              const SizedBox(height: 24),
              // Live preview: the form "becomes" a member card.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _name,
                builder: (_, v, __) => _PreviewCard(name: v.text.trim()),
              ),
              const SizedBox(height: 24),
              AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Nama lengkap',
                      controller: _name,
                      hint: 'Contoh: Siti Aminah',
                      icon: Icons.person_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      inputFormatters: [LengthLimitingTextInputFormatter(40)],
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Nama wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Nomor telepon',
                      controller: _phone,
                      hint: '628123456789',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      helper: 'Awali dengan 62, contoh 628123456789',
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(14),
                      ],
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return 'Nomor telepon wajib diisi';
                        return t.length < 10
                            ? 'Nomor telepon terlalu pendek'
                            : null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Email (opsional)',
                      controller: _email,
                      hint: 'nama@email.com',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return null;
                        final ok =
                            RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
                        return ok ? null : 'Format email tidak valid';
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Alamat',
                      controller: _address,
                      hint: 'Jalan, RT/RW, kelurahan',
                      icon: Icons.home_outlined,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      autofillHints: const [AutofillHints.fullStreetAddress],
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 24),
                AppErrorBanner(message: _error!),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        child: FilledButton(
          onPressed: _submitting ? null : _submit,
          style: appPrimaryButton(),
          child: _submitting
              ? const AppButtonSpinner()
              : const Text('Daftarkan nasabah'),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandDark, AppColors.brandMid],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          AppAvatar(name: name.isEmpty ? '?' : name, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Nama nasabah' : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(
                    color:
                        Colors.white.withValues(alpha: name.isEmpty ? 0.6 : 1),
                  ),
                ),
                Text(
                  'Saldo awal ${rupiahFormat.format(0)}',
                  style: AppText.caption
                      .copyWith(color: Colors.white.withValues(alpha: 0.8)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
