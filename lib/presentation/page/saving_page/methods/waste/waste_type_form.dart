import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:waste_app/domain/waste.dart';
import 'package:waste_app/presentation/page/saving_page/methods/waste/add_waste.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';
import 'package:waste_app/presentation/widgets/success_screen.dart';

/// Add or edit a waste type (name + price per ons / 100 g).
///
/// With [sampah] it edits that type and pops with the updated map;
/// without it, it creates a new type and shows a success screen.
class WasteTypeForm extends StatefulWidget {
  const WasteTypeForm({super.key, this.sampah, this.existingNames = const []});

  final Map<String, dynamic>? sampah;

  /// Names already in use, to catch duplicates before hitting the API.
  final List<String> existingNames;

  @override
  State<WasteTypeForm> createState() => _WasteTypeFormState();
}

class _WasteTypeFormState extends State<WasteTypeForm> {
  final _formKey = GlobalKey<FormState>();
  late final String _originalName = '${widget.sampah?['name'] ?? ''}'.trim();
  late final num? _originalPrice =
      num.tryParse('${widget.sampah?['pricePer100Gram']}');

  late final _name = TextEditingController(text: _originalName);
  late final _price = TextEditingController(
    text: _originalPrice == null
        ? ''
        : AppThousandsFormatter.format(_originalPrice.round()),
  );

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.sampah != null;
  int get _priceValue => AppThousandsFormatter.parse(_price.text) ?? 0;
  bool get _priceChanged => _isEdit && _priceValue != _originalPrice;
  bool get _changed =>
      !_isEdit || _name.text.trim() != _originalName || _priceChanged;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  String? _validateName(String? v) {
    final t = v?.trim() ?? '';
    if (t.length < 2) return 'Nama jenis wajib diisi';
    final taken = widget.existingNames.any((n) =>
        n.trim().toLowerCase() == t.toLowerCase() &&
        n.trim().toLowerCase() != _originalName.toLowerCase());
    return taken ? 'Jenis "$t" sudah ada' : null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    final name = _name.text.trim();
    final price = _priceValue;
    setState(() => _saving = true);
    try {
      final api = Waste();
      if (_isEdit) {
        await api.updateWaste('${widget.sampah!['id']}', name, '$price');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$name diperbarui',
              style: AppText.body.copyWith(color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.brandDark,
        ));
        Navigator.pop(context, {
          ...widget.sampah!,
          'name': name,
          'pricePer100Gram': price,
        });
        return;
      }

      await api.newWaste(name, '$price');
      if (!mounted) return;
      final names = [...widget.existingNames, name];
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => SuccessScreen(
            title: 'Jenis sampah ditambahkan!',
            message: '$name sekarang bisa dipilih saat nasabah menabung.',
            highlightLabel: 'Harga per ons',
            highlight: rupiahFormat.format(price),
            rows: [
              ('Jenis', name),
              ('Harga per kg', rupiahFormat.format(price * 10)),
            ],
            primaryLabel: 'Selesai',
            onPrimary: () => Navigator.pop(ctx),
            secondaryLabel: 'Tambah lagi',
            onSecondary: () => Navigator.pushReplacement(
              ctx,
              MaterialPageRoute(builder: (_) => AddWaste(existingNames: names)),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final detail = e.toString().replaceFirst('Exception:', '').trim();
      setState(() {
        _saving = false;
        _error = detail.isEmpty || detail.length > 160
            ? 'Jenis sampah gagal disimpan. Coba lagi.'
            : detail;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar(_isEdit ? 'Ubah Jenis Sampah' : 'Tambah Jenis Sampah'),
      body: Form(
        key: _formKey,
        onChanged: () => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(
              _isEdit
                  ? 'Harga baru dipakai untuk setoran berikutnya.'
                  : 'Jenis baru langsung bisa dipilih saat nasabah menabung.',
              style: AppText.body
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 24),
            // Live preview of how the type appears in price lists.
            _Preview(
              name: _name.text.trim(),
              pricePerOns: _priceValue,
              previousPrice: _priceChanged ? _originalPrice : null,
            ),
            const SizedBox(height: 24),
            AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  AppTextField(
                    label: 'Nama jenis',
                    controller: _name,
                    hint: 'Contoh: Botol plastik PET',
                    icon: Icons.recycling_rounded,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(40)],
                    validator: _validateName,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Harga per ons',
                    controller: _price,
                    hint: '0',
                    icon: Icons.sell_outlined,
                    suffixText: '/ons',
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    helper: '1 ons = 100 gram',
                    inputFormatters: const [
                      AppThousandsFormatter(maxDigits: 7)
                    ],
                    validator: (v) =>
                        (AppThousandsFormatter.parse(v ?? '') ?? 0) <= 0
                            ? 'Harga wajib diisi'
                            : null,
                  ),
                ],
              ),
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
          onPressed: _saving || !_changed ? null : _save,
          style: appPrimaryButton(),
          child: _saving
              ? const AppButtonSpinner()
              : Text(!_isEdit
                  ? 'Simpan jenis sampah'
                  : _changed
                      ? 'Simpan perubahan'
                      : 'Belum ada perubahan'),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.name,
    required this.pricePerOns,
    this.previousPrice,
  });

  final String name;
  final int pricePerOns;
  final num? previousPrice;

  @override
  Widget build(BuildContext context) {
    final white60 = Colors.white.withValues(alpha: 0.6);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.recycling_rounded,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name.isEmpty ? 'Nama jenis sampah' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                      color: name.isEmpty ? white60 : Colors.white,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: rupiahFormat.format(pricePerOns)),
              TextSpan(
                text: ' /ons',
                style: AppText.body.copyWith(color: white60),
              ),
            ]),
            style: AppText.display
                .copyWith(color: pricePerOns == 0 ? white60 : Colors.white),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip('≈ ${rupiahFormat.format(pricePerOns * 10)} /kg'),
              if (previousPrice != null)
                _chip('Sebelumnya ${rupiahFormat.format(previousPrice)}',
                    icon: Icons.history_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, {IconData? icon}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: AppColors.cream),
              const SizedBox(width: 4),
            ],
            Text(text,
                style: AppText.caption.copyWith(
                    color: Colors.white, fontFeatures: AppText.tabular)),
          ],
        ),
      );
}
