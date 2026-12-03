import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:waste_app/domain/customers.dart';
import 'package:waste_app/presentation/page/customers_page/methods/list_customers/list_customers.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';
import 'package:waste_app/presentation/widgets/success_screen.dart';

/// "Penarikan Saldo Nasabah": pick a customer, enter an amount, confirm.
class LiquidityCustomers extends StatefulWidget {
  const LiquidityCustomers({super.key, this.initialCustomer});

  /// Pre-selects a customer by name.
  final String? initialCustomer;

  @override
  State<LiquidityCustomers> createState() => _LiquidityCustomersState();
}

class _LiquidityCustomersState extends State<LiquidityCustomers> {
  static const _quickAmounts = [10000, 25000, 50000, 100000];
  static const _noteIdeas = [
    'Tarik tunai',
    'Kebutuhan harian',
    'Biaya sekolah'
  ];

  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  late Future<CustomerDirectory> _future;
  CustomerDirectory? _dir;
  String? _customer;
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

  Future<CustomerDirectory> _load() async {
    final dir = await CustomerDirectory.load();
    if (mounted) {
      setState(() {
        _dir = dir;
        final want = _customer ?? widget.initialCustomer;
        final exists = dir.customers.any((c) => '${c['name']}' == want);
        _customer = exists ? want : null;
      });
    }
    return dir;
  }

  void _retry() {
    setState(() {
      _future = _load();
    });
  }

  // Balances are optional in [CustomerDirectory]; without them we can't cap.
  bool get _balanceKnown => _dir?.balances.isNotEmpty ?? false;
  num get _balance => _dir?.balances[_customer] ?? 0;
  int get _value => AppThousandsFormatter.parse(_amount.text) ?? 0;
  bool get _overBalance => _balanceKnown && _value > _balance;

  void _setAmount(num v) {
    final text = AppThousandsFormatter.format(v);
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  Future<void> _pickCustomer() async {
    final dir = _dir;
    if (dir == null) return;
    final picked = await showAppSheet<String>(
      context,
      title: 'Pilih nasabah',
      tall: true,
      builder: (_) => _CustomerSheet(
        dir: dir,
        selected: _customer,
        balanceKnown: _balanceKnown,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customer = picked;
      // Clamp an amount that no longer fits the new customer's balance.
      if (_balanceKnown && _value > _balance) _amount.clear();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _showErrors = true;
    });
    final formOk = _formKey.currentState!.validate();
    if (_customer == null || !formOk) return;

    final name = _customer!;
    final amount = _value;
    final note = _note.text.trim();
    final remaining = _balance - amount;

    final ok = await showAppSheet<bool>(
      context,
      title: 'Konfirmasi penarikan',
      builder: (ctx) => _ConfirmSheet(
        rows: [
          ('Nasabah', name),
          ('Jumlah', rupiahFormat.format(amount)),
          if (_balanceKnown) ('Sisa saldo', rupiahFormat.format(remaining)),
          ('Catatan', note),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await Customer().liquidityCustomer(name, amount.toDouble(), note);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => SuccessScreen(
            title: 'Penarikan berhasil!',
            message: 'Serahkan uangnya kepada $name.',
            highlightLabel: 'Jumlah ditarik',
            highlight: rupiahFormat.format(amount),
            rows: [
              ('Nasabah', name),
              if (_balanceKnown) ('Sisa saldo', rupiahFormat.format(remaining)),
              ('Catatan', note),
            ],
            primaryLabel: 'Selesai',
            onPrimary: () => Navigator.pop(ctx),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final detail = e.toString().replaceFirst('Exception:', '').trim();
      setState(() {
        _submitting = false;
        _error = detail.isEmpty || detail.length > 160
            ? 'Penarikan gagal. Periksa data lalu coba lagi.'
            : detail;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Tarik Saldo'),
      body: FutureBuilder<CustomerDirectory>(
        future: _future,
        builder: (context, snap) {
          if (_dir == null) {
            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  AppCard(
                    child: AppStateMessage(
                      icon: Icons.cloud_off_rounded,
                      color: AppColors.errorDark,
                      title: 'Gagal memuat nasabah',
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
          return _form();
        },
      ),
      bottomNavigationBar: _dir == null
          ? null
          : AppBottomBar(
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                style: appPrimaryButton(),
                child: _submitting
                    ? const AppButtonSpinner()
                    : Text(_value > 0 && !_overBalance
                        ? 'Tarik ${rupiahFormat.format(_value)}'
                        : 'Tarik saldo'),
              ),
            ),
    );
  }

  Widget _form() {
    final dir = _dir!;
    final customerMissing = _showErrors && _customer == null;
    final hasBalance = !_balanceKnown || _balance > 0;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          const _Label('Nasabah'),
          const SizedBox(height: 12),
          AppCard(
            borderColor: customerMissing ? AppColors.errorDark : null,
            child: Column(
              children: [
                InkWell(
                  onTap: _pickCustomer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        if (_customer == null)
                          AppIconTile(
                            icon: Icons.person_outline_rounded,
                            color: customerMissing
                                ? AppColors.errorDark
                                : AppColors.brandDark,
                          )
                        else
                          AppAvatar(name: _customer!),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _customer ?? 'Pilih nasabah',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body.copyWith(
                                  color: _customer == null
                                      ? AppColors.ink.withValues(alpha: 0.6)
                                      : AppColors.ink,
                                ),
                              ),
                              Text(
                                _customer == null
                                    ? '${dir.customers.length} nasabah terdaftar'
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
                if (_customer != null && _balanceKnown) ...[
                  Divider(
                      height: 1, color: AppColors.ink.withValues(alpha: 0.06)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text('Saldo tersedia',
                              style: AppText.body.copyWith(
                                  color: AppColors.ink.withValues(alpha: 0.6))),
                        ),
                        Text(
                          rupiahFormat.format(_balance),
                          style: AppText.title.copyWith(
                            color: hasBalance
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
          if (customerMissing) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text('Pilih nasabah terlebih dahulu',
                  style: AppText.caption.copyWith(color: AppColors.errorDark)),
            ),
          ],
          if (_customer != null && !hasBalance) ...[
            const SizedBox(height: 12),
            const AppInfoNote(
              icon: Icons.savings_outlined,
              message: 'Saldo nasabah ini masih kosong. Tabung sampah dulu '
                  'sebelum melakukan penarikan.',
            ),
          ],
          const SizedBox(height: 32),
          const _Label('Jumlah penarikan'),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [AppThousandsFormatter(maxDigits: 10)],
                  onChanged: (_) => setState(() {}),
                  style: AppText.display,
                  cursorColor: AppColors.brandDark,
                  decoration: appInputDecoration(hint: '0').copyWith(
                    // A prefix icon stays visible while empty, unlike prefixText.
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 16, right: 8),
                      child: Text('Rp',
                          style: AppText.display.copyWith(
                              color: AppColors.ink.withValues(alpha: 0.4))),
                    ),
                    prefixIconConstraints: const BoxConstraints(),
                    hintStyle: AppText.display
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.2)),
                  ),
                  validator: (_) {
                    if (_value <= 0) return 'Masukkan jumlah penarikan';
                    if (_overBalance) {
                      return 'Melebihi saldo ${rupiahFormat.format(_balance)}';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in _quickAmounts)
                      _Pill(
                        label: AppThousandsFormatter.format(a),
                        selected: _value == a,
                        enabled: _customer == null ||
                            !_balanceKnown ||
                            a <= _balance,
                        onTap: () => _setAmount(a),
                      ),
                    if (_balanceKnown && _balance > 0)
                      _Pill(
                        label: 'Semua saldo',
                        selected: _value == _balance.floor(),
                        onTap: () => _setAmount(_balance.floor()),
                      ),
                  ],
                ),
                if (_customer != null &&
                    _balanceKnown &&
                    _value > 0 &&
                    !_overBalance) ...[
                  const SizedBox(height: 16),
                  Divider(
                      height: 1, color: AppColors.ink.withValues(alpha: 0.06)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Sisa saldo setelah ditarik',
                            style: AppText.caption.copyWith(
                                color: AppColors.ink.withValues(alpha: 0.6))),
                      ),
                      Text(
                        rupiahFormat.format(_balance - _value),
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
          const _Label('Catatan'),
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
                  inputFormatters: [LengthLimitingTextInputFormatter(100)],
                  decoration: appInputDecoration(
                    hint: 'Contoh: Untuk biaya sekolah',
                    icon: Icons.notes_rounded,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Catatan wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final idea in _noteIdeas)
                      _Pill(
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

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.body.copyWith(fontWeight: FontWeight.w700));
}

/// Tappable suggestion chip (quick amounts, note ideas).
class _Pill extends StatelessWidget {
  const _Pill({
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

class _CustomerSheet extends StatefulWidget {
  const _CustomerSheet({
    required this.dir,
    required this.selected,
    required this.balanceKnown,
  });

  final CustomerDirectory dir;
  final String? selected;
  final bool balanceKnown;

  @override
  State<_CustomerSheet> createState() => _CustomerSheetState();
}

class _CustomerSheetState extends State<_CustomerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final all = widget.dir.customers;
    final results = q.isEmpty
        ? all
        : all.where((c) => '${c['name']}'.toLowerCase().contains(q)).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: TextField(
            autofocus: all.length > 8,
            onChanged: (v) => setState(() => _query = v),
            style: AppText.body,
            cursorColor: AppColors.brandDark,
            decoration: appInputDecoration(
              hint: 'Cari nama nasabah',
              icon: Icons.search_rounded,
            ),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            children: [
              for (final c in results) _tile(c),
              if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    q.isEmpty
                        ? 'Belum ada nasabah terdaftar.'
                        : 'Tidak ada nasabah bernama "${_query.trim()}".',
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

  Widget _tile(dynamic c) {
    final name = '${c['name']}';
    final balance = widget.dir.balanceOf(c);
    final empty = widget.balanceKnown && balance <= 0;
    return ListTile(
      enabled: !empty,
      onTap: () => Navigator.pop(context, name),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: Opacity(opacity: empty ? 0.5 : 1, child: AppAvatar(name: name)),
      title: Text(name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body.copyWith(
              color: empty ? AppColors.ink.withValues(alpha: 0.4) : null)),
      subtitle: widget.balanceKnown
          ? Text(
              empty ? 'Saldo kosong' : rupiahFormat.format(balance),
              style: AppText.caption.copyWith(
                color: empty
                    ? AppColors.ink.withValues(alpha: 0.4)
                    : AppColors.brandDark,
                fontWeight: FontWeight.w700,
                fontFeatures: AppText.tabular,
              ),
            )
          : null,
      trailing: name == widget.selected
          ? const Icon(Icons.check_circle_rounded, color: AppColors.brandDark)
          : null,
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                    style: (rows[i].$1 == 'Jumlah'
                            ? AppText.title.copyWith(color: AppColors.brandDark)
                            : AppText.body
                                .copyWith(fontWeight: FontWeight.w700))
                        .copyWith(fontFeatures: AppText.tabular),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          const AppInfoNote(
            icon: Icons.info_outline_rounded,
            message: 'Saldo nasabah langsung berkurang setelah dikonfirmasi.',
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: appSecondaryButton(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: appPrimaryButton(),
                  child: const Text('Ya, tarik'),
                ),
              ),
            ],
          ),
        ],
      ),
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
        AppSkeleton(width: 96, height: 14),
        SizedBox(height: 12),
        AppSkeleton(height: 72, radius: 24),
        SizedBox(height: 32),
        AppSkeleton(width: 128, height: 14),
        SizedBox(height: 12),
        AppSkeleton(height: 152, radius: 24),
        SizedBox(height: 32),
        AppSkeleton(width: 72, height: 14),
        SizedBox(height: 12),
        AppSkeleton(height: 128, radius: 24),
      ],
    );
  }
}
