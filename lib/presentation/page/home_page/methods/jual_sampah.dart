import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:waste_app/domain/waste.dart';
import 'package:waste_app/presentation/page/home_page/methods/riwayat.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';
import 'package:waste_app/presentation/widgets/success_screen.dart';

/// Kilograms with up to 2 decimals, Indonesian style: 1.234,25
final _kg = NumberFormat('#,##0.##', 'id_ID');

/// Same, without grouping, for writing back into the input field.
final _kgInput = NumberFormat('0.##', 'id_ID');

String _kgText(num v) => '${_kg.format(v)} kg';

/// A waste type with its current stock (null when stock couldn't be loaded).
class _Stock {
  const _Stock(this.id, this.name, this.kg);
  final String id;
  final String name;
  final double? kg;
}

/// "Jual / Setor": records waste leaving the bank (sold or handed over).
class SellWaste extends StatefulWidget {
  const SellWaste({super.key});

  @override
  State<SellWaste> createState() => _SellWasteState();
}

class _SellWasteState extends State<SellWaste> {
  static const _quickKg = [1, 5, 10, 25];
  static const _noteIdeas = [
    'Dijual ke pengepul',
    'Setor ke bank sampah induk',
    'Didaur ulang',
  ];

  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  late Future<List<_Stock>> _future;
  List<_Stock>? _types;
  _Stock? _type;
  bool _submitting = false;
  bool _showErrors = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<List<_Stock>> _load() async {
    final api = Waste();
    final typesF = api.getWaste();
    // Stock is a nice-to-have: selling still works without it.
    final amountsF = api
        .getWasteAmounts()
        .then<List<dynamic>?>((v) => v, onError: (_) => null);
    final types = await typesF;
    final amounts = await amountsF;
    final stock = amounts == null
        ? null
        : <String, double>{
            for (final a in amounts)
              '${a['wasteTypeId']}':
                  num.tryParse('${a['totalAmount']}')?.toDouble() ?? 0,
          };
    final list = [
      for (final t in types)
        _Stock('${t['id']}', '${t['name']}',
            stock == null ? null : (stock['${t['id']}'] ?? 0)),
    ]..sort((a, b) {
        // Most stock first, then by name.
        final byKg = (b.kg ?? 0).compareTo(a.kg ?? 0);
        return byKg != 0
            ? byKg
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    if (mounted) {
      setState(() {
        _types = list;
        if (_type != null) {
          _type = list.where((t) => t.id == _type!.id).firstOrNull;
        }
      });
    }
    return list;
  }

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  double get _value =>
      double.tryParse(_amount.text.trim().replaceAll(',', '.')) ?? 0;
  double? get _stock => _type?.kg;
  bool get _overStock => _stock != null && _value > _stock! + 1e-9;

  void _setAmount(num v) {
    final text = _kgInput.format(v);
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  Future<void> _pickType() async {
    final types = _types;
    if (types == null) return;
    final picked = await showAppSheet<_Stock>(
      context,
      title: 'Pilih jenis sampah',
      tall: true,
      builder: (ctx) => _TypeSheet(types: types, selected: _type),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _type = picked;
      if (_overStock) _amount.clear();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _showErrors = true;
    });
    final formOk = _formKey.currentState!.validate();
    if (_type == null || !formOk) return;

    final type = _type!;
    final kg = _value;
    final note = _note.text.trim();
    final remaining = type.kg == null ? null : type.kg! - kg;

    final ok = await showAppConfirmSheet(
      context,
      title: 'Konfirmasi penjualan',
      confirmLabel: 'Ya, catat',
      emphasize: 'Jumlah',
      rows: [
        ('Jenis', type.name),
        ('Jumlah', _kgText(kg)),
        if (remaining != null) ('Sisa stok', _kgText(remaining)),
        if (note.isNotEmpty) ('Catatan', note),
      ],
      note: 'Pastikan berat sudah ditimbang sebelum dicatat.',
    );
    if (!ok || !mounted) return;

    setState(() => _submitting = true);
    try {
      await Waste().sellWaste(type.id, kg, note);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => SuccessScreen(
            title: 'Penjualan tercatat!',
            message: '${type.name} sudah keluar dari stok bank sampah.',
            highlightLabel: 'Jumlah keluar',
            highlight: _kgText(kg),
            rows: [
              ('Jenis', type.name),
              if (remaining != null) ('Sisa stok', _kgText(remaining)),
              if (note.isNotEmpty) ('Catatan', note),
            ],
            primaryLabel: 'Selesai',
            onPrimary: () => Navigator.pop(ctx),
            secondaryLabel: 'Lihat riwayat',
            onSecondary: () => Navigator.pushReplacement(
              ctx,
              MaterialPageRoute(builder: (_) => const WasteHistory()),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final detail = e.toString().replaceFirst('Exception:', '').trim();
      setState(() {
        _submitting = false;
        _error = detail.isEmpty || detail.length > 160
            ? 'Penjualan gagal dicatat. Coba lagi.'
            : detail;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Jual / Setor Sampah'),
      body: FutureBuilder<List<_Stock>>(
        future: _future,
        builder: (context, snap) {
          if (_types == null) {
            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  AppCard(
                    child: AppStateMessage(
                      icon: Icons.cloud_off_rounded,
                      color: AppColors.errorDark,
                      title: 'Gagal memuat jenis sampah',
                      subtitle: 'Periksa koneksi internet lalu coba lagi.',
                      cta: 'Coba lagi',
                      onCta: _retry,
                    ),
                  ),
                ],
              );
            }
            return const _FormSkeleton();
          }
          if (_types!.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: const [
                AppCard(
                  child: AppStateMessage(
                    icon: Icons.recycling_rounded,
                    title: 'Belum ada jenis sampah',
                    subtitle:
                        'Tambahkan jenis sampah di menu Tabung › Kelola terlebih dahulu.',
                  ),
                ),
              ],
            );
          }
          return _form();
        },
      ),
      bottomNavigationBar: (_types?.isEmpty ?? true)
          ? null
          : AppBottomBar(
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                style: appPrimaryButton(),
                child: _submitting
                    ? const AppButtonSpinner()
                    : Text(_value > 0 && !_overStock
                        ? 'Catat ${_kgText(_value)}'
                        : 'Catat penjualan'),
              ),
            ),
    );
  }

  Widget _form() {
    final types = _types!;
    final typeMissing = _showErrors && _type == null;
    final stockKnown = types.any((t) => t.kg != null);
    final totalStock = types.fold<double>(0, (s, t) => s + (t.kg ?? 0));
    final hasStock = _stock == null || _stock! > 0;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(
            'Catat sampah yang keluar dari bank sampah, '
            'misalnya dijual ke pengepul.',
            style: AppText.body
                .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
          ),
          if (stockKnown) ...[
            const SizedBox(height: 16),
            _StockBanner(totalKg: totalStock, types: types.length),
          ],
          const SizedBox(height: 32),
          const AppSectionLabel('Jenis sampah'),
          const SizedBox(height: 12),
          AppCard(
            borderColor: typeMissing ? AppColors.errorDark : null,
            child: Column(
              children: [
                InkWell(
                  onTap: _pickType,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        AppIconTile(
                          icon: Icons.recycling_rounded,
                          color: typeMissing
                              ? AppColors.errorDark
                              : AppColors.brandDark,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _type?.name ?? 'Pilih jenis sampah',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body.copyWith(
                                  color: _type == null
                                      ? AppColors.ink.withValues(alpha: 0.6)
                                      : AppColors.ink,
                                ),
                              ),
                              Text(
                                _type == null
                                    ? '${types.length} jenis tersedia'
                                    : 'Ketuk untuk mengganti',
                                style: AppText.caption.copyWith(
                                    color:
                                        AppColors.ink.withValues(alpha: 0.5)),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: AppColors.ink.withValues(alpha: 0.3)),
                      ],
                    ),
                  ),
                ),
                if (_stock != null) ...[
                  Divider(
                      height: 1, color: AppColors.ink.withValues(alpha: 0.06)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text('Stok tersedia',
                              style: AppText.body.copyWith(
                                  color: AppColors.ink.withValues(alpha: 0.6))),
                        ),
                        Text(
                          _kgText(_stock!),
                          style: AppText.title.copyWith(
                            color: hasStock
                                ? AppColors.brandDark
                                : AppColors.ink.withValues(alpha: 0.4),
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (typeMissing) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text('Pilih jenis sampah terlebih dahulu',
                  style: AppText.caption.copyWith(color: AppColors.errorDark)),
            ),
          ],
          if (_type != null && !hasStock) ...[
            const SizedBox(height: 12),
            const AppInfoNote(
              icon: Icons.inventory_2_outlined,
              message: 'Stok jenis ini kosong. Pilih jenis lain atau tunggu '
                  'setoran dari nasabah.',
            ),
          ],
          const SizedBox(height: 32),
          const AppSectionLabel('Berat yang keluar'),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,5}([.,]\d{0,2})?')),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: AppText.display,
                  cursorColor: AppColors.brandDark,
                  decoration: appInputDecoration(hint: '0').copyWith(
                    hintStyle: AppText.display
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.2)),
                    suffixIcon: Padding(
                      padding: const EdgeInsets.only(left: 8, right: 16),
                      child: Text('kg',
                          style: AppText.title.copyWith(
                              color: AppColors.ink.withValues(alpha: 0.4))),
                    ),
                    suffixIconConstraints: const BoxConstraints(),
                  ),
                  validator: (_) {
                    if (_value <= 0) return 'Masukkan berat sampah';
                    if (_overStock) {
                      return 'Melebihi stok ${_kgText(_stock!)}';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in _quickKg)
                      AppPill(
                        label: '$k kg',
                        selected: _value == k,
                        enabled: _stock == null || k <= _stock!,
                        onTap: () => _setAmount(k),
                      ),
                    if (_stock != null && _stock! > 0)
                      AppPill(
                        label: 'Semua stok',
                        selected: (_value - _stock!).abs() < 0.005,
                        onTap: () => _setAmount(_stock!),
                      ),
                  ],
                ),
                if (_stock != null && _value > 0 && !_overStock) ...[
                  const SizedBox(height: 16),
                  Divider(
                      height: 1, color: AppColors.ink.withValues(alpha: 0.06)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Sisa stok setelah dicatat',
                            style: AppText.caption.copyWith(
                                color: AppColors.ink.withValues(alpha: 0.6))),
                      ),
                      Text(
                        _kgText(_stock! - _value),
                        style: AppText.body.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppText.tabular),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          const AppSectionLabel('Catatan (opsional)'),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _note,
                  onChanged: (_) => setState(() {}),
                  style: AppText.body,
                  cursorColor: AppColors.brandDark,
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [LengthLimitingTextInputFormatter(200)],
                  decoration: appInputDecoration(
                    hint: 'Contoh: Pengepul Pak Darto',
                    icon: Icons.notes_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final idea in _noteIdeas)
                      AppPill(
                        label: idea,
                        selected: _note.text.trim() == idea,
                        onTap: () {
                          _note.text = idea;
                          setState(() {});
                        },
                      ),
                  ],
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
    );
  }
}

class _StockBanner extends StatelessWidget {
  const _StockBanner({required this.totalKg, required this.types});
  final double totalKg;
  final int types;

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
        children: [
          const Icon(Icons.inventory_2_outlined,
              color: AppColors.brandDark, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Stok gudang saat ini',
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.8))),
          ),
          Text(
            _kgText(totalKg),
            style: AppText.body.copyWith(
                fontWeight: FontWeight.w700, fontFeatures: AppText.tabular),
          ),
        ],
      ),
    );
  }
}

class _TypeSheet extends StatefulWidget {
  const _TypeSheet({required this.types, required this.selected});
  final List<_Stock> types;
  final _Stock? selected;

  @override
  State<_TypeSheet> createState() => _TypeSheetState();
}

class _TypeSheetState extends State<_TypeSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final results = q.isEmpty
        ? widget.types
        : widget.types.where((t) => t.name.toLowerCase().contains(q)).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.types.length > 6)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: AppText.body,
              cursorColor: AppColors.brandDark,
              decoration: appInputDecoration(
                hint: 'Cari jenis sampah',
                icon: Icons.search_rounded,
              ),
            ),
          ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            children: [
              for (final t in results) _tile(t),
              if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Tidak ada jenis bernama "${_query.trim()}".',
                    textAlign: TextAlign.center,
                    style: AppText.body
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile(_Stock t) {
    final empty = t.kg != null && t.kg! <= 0;
    final muted = AppColors.ink.withValues(alpha: 0.4);
    return ListTile(
      enabled: !empty,
      onTap: () => Navigator.pop(context, t),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: AppIconTile(
        icon: Icons.recycling_rounded,
        color:
            empty ? AppColors.ink.withValues(alpha: 0.3) : AppColors.brandDark,
      ),
      title: Text(t.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body.copyWith(color: empty ? muted : null)),
      subtitle: t.kg == null
          ? null
          : Text(
              empty ? 'Stok kosong' : 'Stok ${_kgText(t.kg!)}',
              style: AppText.caption.copyWith(
                color: empty ? muted : AppColors.brandDark,
                fontWeight: FontWeight.w700,
                fontFeatures: AppText.tabular,
              ),
            ),
      trailing: t.id == widget.selected?.id
          ? const Icon(Icons.check_circle_rounded, color: AppColors.brandDark)
          : null,
    );
  }
}

class _FormSkeleton extends StatelessWidget {
  const _FormSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: const [
        AppSkeleton(height: 14),
        SizedBox(height: 16),
        AppSkeleton(height: 52, radius: 16),
        SizedBox(height: 32),
        AppSkeleton(width: 112, height: 14),
        SizedBox(height: 12),
        AppSkeleton(height: 72, radius: 24),
        SizedBox(height: 32),
        AppSkeleton(width: 128, height: 14),
        SizedBox(height: 12),
        AppSkeleton(height: 152, radius: 24),
      ],
    );
  }
}
