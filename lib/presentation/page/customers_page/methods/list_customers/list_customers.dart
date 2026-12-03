import 'package:flutter/material.dart';
import 'package:waste_app/domain/customers.dart';
import 'package:waste_app/presentation/page/customers_page/methods/list_customers/detail_customers.dart';
import 'package:waste_app/presentation/page/customers_page/methods/new_customers/new_customers.dart';
import 'package:waste_app/presentation/page/saving_page/methods/balance/tarik_saldo.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';

/// Customers plus their balance, keyed by name (the API links them by name).
class CustomerDirectory {
  CustomerDirectory(this.customers, this.balances);
  final List<dynamic> customers;
  final Map<String, num> balances;

  num balanceOf(dynamic c) => balances['${c['name']}'] ?? 0;
  num get totalBalance => balances.values.fold<num>(0, (s, v) => s + v);

  static Future<CustomerDirectory> load() async {
    final api = Customer();
    final customersF = api.getCustomer();
    // Balances are a nice-to-have: the list still works without them.
    final balancesF = api.getBalance().catchError((_) => <dynamic>[]);
    final customers = [...await customersF]..sort((a, b) =>
        '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()));
    final balances = <String, num>{
      for (final b in await balancesF)
        '${b['name']}': num.tryParse('${b['totalBalance']}') ?? 0,
    };
    return CustomerDirectory(customers, balances);
  }
}

class ListCustomers extends StatefulWidget {
  const ListCustomers({super.key});

  @override
  State<ListCustomers> createState() => _ListCustomersState();
}

class _ListCustomersState extends State<ListCustomers> {
  late Future<CustomerDirectory> _future;
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = CustomerDirectory.load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = CustomerDirectory.load();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // Rendered by the FutureBuilder.
    }
  }

  Future<void> _openDetail(dynamic nasabah) async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailCustomer(nasabah: nasabah)),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _register() async {
    final name = await Navigator.push<String>(
      context,
      MaterialPageRoute(
          builder: (_) => const NewCustomerScreen(returnName: true)),
    );
    if (name != null && mounted) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$name berhasil didaftarkan',
            style: AppText.body.copyWith(color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.brandDark,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Daftar Nasabah', actions: [
        IconButton(
          onPressed: _register,
          tooltip: 'Daftarkan nasabah baru',
          icon: const Icon(Icons.person_add_alt_rounded,
              color: AppColors.brandDark),
        ),
        const SizedBox(width: 8),
      ]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              style: AppText.body,
              cursorColor: AppColors.brandDark,
              textInputAction: TextInputAction.search,
              decoration: appInputDecoration(
                hint: 'Cari nama atau nomor telepon',
                icon: Icons.search_rounded,
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: Icon(Icons.close_rounded,
                            color: AppColors.ink.withValues(alpha: 0.5)),
                      ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.brandDark,
              onRefresh: _refresh,
              child: FutureBuilder<CustomerDirectory>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const _ListSkeleton();
                  }
                  if (snap.hasError || !snap.hasData) {
                    return _scrollable(AppStateMessage(
                      icon: Icons.cloud_off_rounded,
                      color: AppColors.errorDark,
                      title: 'Gagal memuat nasabah',
                      subtitle: 'Periksa koneksi internet lalu coba lagi.',
                      cta: 'Coba lagi',
                      onCta: _refresh,
                    ));
                  }
                  return _list(snap.data!);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LiquidityCustomers()),
        ).then((_) {
          if (mounted) _refresh();
        }),
        backgroundColor: AppColors.brandDark,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.payments_outlined),
        label: Text('Tarik saldo',
            style: AppText.body
                .copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _scrollable(Widget child) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 48),
        children: [child],
      );

  Widget _list(CustomerDirectory dir) {
    if (dir.customers.isEmpty) {
      return _scrollable(AppStateMessage(
        icon: Icons.groups_outlined,
        title: 'Belum ada nasabah',
        subtitle: 'Daftarkan nasabah pertama agar bisa mulai menabung sampah.',
        cta: 'Daftarkan nasabah',
        onCta: _register,
      ));
    }

    final q = _query.toLowerCase().trim();
    final results = q.isEmpty
        ? dir.customers
        : dir.customers.where((c) {
            return '${c['name']}'.toLowerCase().contains(q) ||
                '${c['phoneNumber'] ?? ''}'.contains(q);
          }).toList();

    if (results.isEmpty) {
      return _scrollable(AppStateMessage(
        icon: Icons.person_search_outlined,
        title: 'Tidak ditemukan',
        subtitle: 'Tidak ada nasabah yang cocok dengan "$_query".',
        cta: 'Daftarkan nasabah baru',
        onCta: _register,
      ));
    }

    // Group A–Z when browsing; a flat list while searching.
    final groups = <String, List<dynamic>>{};
    for (final c in results) {
      final name = '${c['name']}'.trim();
      final key =
          q.isNotEmpty ? '' : (name.isEmpty ? '#' : name[0].toUpperCase());
      groups.putIfAbsent(key, () => []).add(c);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 120),
      children: [
        Text(
          q.isEmpty
              ? '${dir.customers.length} nasabah · total saldo ${rupiahFormat.format(dir.totalBalance)}'
              : '${results.length} hasil',
          style: AppText.caption
              .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: 16),
        for (final entry in groups.entries) ...[
          if (entry.key.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(entry.key,
                  style: AppText.caption.copyWith(
                      color: AppColors.brandDark, fontWeight: FontWeight.w700)),
            ),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < entry.value.length; i++) ...[
                  if (i > 0)
                    Divider(
                        height: 1,
                        indent: 72,
                        color: AppColors.ink.withValues(alpha: 0.06)),
                  CustomerRow(
                    nasabah: entry.value[i],
                    balance: dir.balanceOf(entry.value[i]),
                    onTap: () => _openDetail(entry.value[i]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class CustomerRow extends StatelessWidget {
  const CustomerRow({
    super.key,
    required this.nasabah,
    required this.balance,
    required this.onTap,
  });

  final dynamic nasabah;
  final num balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = '${nasabah['name']}';
    final phone = '${nasabah['phoneNumber'] ?? ''}'.trim();
    final email = '${nasabah['email'] ?? ''}'.trim();
    final sub = phone.isNotEmpty ? phone : (email.isNotEmpty ? email : '—');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            AppAvatar(name: name),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body),
                  Text(sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.5))),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rupiahFormat.format(balance),
                  style: AppText.body.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppText.tabular,
                    color: balance > 0
                        ? AppColors.brandDark
                        : AppColors.ink.withValues(alpha: 0.4),
                  ),
                ),
                Text('saldo',
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.5))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        const AppSkeleton(width: 200, height: 12),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(height: 24),
                const Row(
                  children: [
                    AppSkeleton(width: 40, height: 40, radius: 20),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppSkeleton(width: 140, height: 12),
                          SizedBox(height: 8),
                          AppSkeleton(width: 96, height: 10),
                        ],
                      ),
                    ),
                    AppSkeleton(width: 72, height: 12),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
