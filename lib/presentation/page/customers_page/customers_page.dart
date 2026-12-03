import 'package:flutter/material.dart';
import 'package:waste_app/presentation/page/customers_page/methods/list_customers/detail_customers.dart';
import 'package:waste_app/presentation/page/customers_page/methods/list_customers/list_customers.dart';
import 'package:waste_app/presentation/page/customers_page/methods/new_customers/new_customers.dart';
import 'package:waste_app/presentation/page/saving_page/methods/balance/tarik_saldo.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';
import 'package:waste_app/presentation/widgets/bottom_navbar.dart';

/// "Nasabah" tab: totals, quick actions, search entry and top balances.
class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  static const _topCount = 4;
  late Future<CustomerDirectory> _future;

  @override
  void initState() {
    super.initState();
    _future = CustomerDirectory.load();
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

  /// Opens [page] and refreshes totals afterwards (they may have changed).
  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.brandDark,
          onRefresh: _refresh,
          child: FutureBuilder<CustomerDirectory>(
            future: _future,
            builder: (context, snap) {
              final loading = snap.connectionState == ConnectionState.waiting;
              final dir = snap.data;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    24, 16, 24, BottomNavbar.clearance(context)),
                children: [
                  const Text('Nasabah', style: AppText.title),
                  Text(
                    'Kelola data dan saldo nasabah bank sampah.',
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                  const SizedBox(height: 16),
                  _TotalsCard(loading: loading, dir: dir),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionTile(
                          icon: Icons.person_add_alt_rounded,
                          title: 'Daftar baru',
                          subtitle: 'Registrasi nasabah',
                          onTap: () => _open(const NewCustomerScreen()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionTile(
                          icon: Icons.payments_outlined,
                          title: 'Tarik saldo',
                          subtitle: 'Cairkan tabungan',
                          onTap: () => _open(const LiquidityCustomers()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Search entry: tapping opens the full, searchable list.
                  AppCard(
                    onTap: () => _open(const ListCustomers()),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded,
                            color: AppColors.ink.withValues(alpha: 0.5),
                            size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Cari nasabah',
                              style: AppText.body.copyWith(
                                  color: AppColors.ink.withValues(alpha: 0.4))),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: AppColors.ink.withValues(alpha: 0.3)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      const Expanded(
                          child: Text('Saldo tertinggi', style: AppText.title)),
                      InkWell(
                        onTap: () => _open(const ListCustomers()),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 12),
                          child: Row(
                            children: [
                              Text('Lihat semua',
                                  style: AppText.caption
                                      .copyWith(color: AppColors.brandDark)),
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward_rounded,
                                  size: 16, color: AppColors.brandDark),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _topList(snap, loading),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _topList(AsyncSnapshot<CustomerDirectory> snap, bool loading) {
    if (loading) {
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (var i = 0; i < _topCount; i++) ...[
              if (i > 0) const SizedBox(height: 24),
              const Row(
                children: [
                  AppSkeleton(width: 40, height: 40, radius: 20),
                  SizedBox(width: 16),
                  Expanded(child: AppSkeleton(height: 12)),
                  SizedBox(width: 48),
                  AppSkeleton(width: 72, height: 12),
                ],
              ),
            ],
          ],
        ),
      );
    }
    if (snap.hasError || !snap.hasData) {
      return AppCard(
        child: AppStateMessage(
          icon: Icons.cloud_off_rounded,
          color: AppColors.errorDark,
          title: 'Gagal memuat nasabah',
          subtitle: 'Periksa koneksi internet lalu coba lagi.',
          cta: 'Coba lagi',
          onCta: _refresh,
        ),
      );
    }
    final dir = snap.data!;
    if (dir.customers.isEmpty) {
      return AppCard(
        child: AppStateMessage(
          icon: Icons.groups_outlined,
          title: 'Belum ada nasabah',
          subtitle:
              'Daftarkan nasabah pertama agar bisa mulai menabung sampah.',
          cta: 'Daftarkan nasabah',
          onCta: () => _open(const NewCustomerScreen()),
        ),
      );
    }

    final top = [...dir.customers]
      ..sort((a, b) => dir.balanceOf(b).compareTo(dir.balanceOf(a)));
    final shown = top.take(_topCount).toList();
    return AppCard(
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0)
              Divider(
                  height: 1,
                  indent: 72,
                  color: AppColors.ink.withValues(alpha: 0.06)),
            CustomerRow(
              nasabah: shown[i],
              balance: dir.balanceOf(shown[i]),
              onTap: () => _open(DetailCustomer(nasabah: shown[i])),
            ),
          ],
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.loading, required this.dir});
  final bool loading;
  final CustomerDirectory? dir;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandDark, AppColors.brandMid],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.28),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -40, top: -48, child: _ring(160, 0.08)),
          Positioned(right: 48, bottom: -72, child: _ring(128, 0.06)),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total saldo nasabah',
                    style: AppText.body
                        .copyWith(color: Colors.white.withValues(alpha: 0.8))),
                const SizedBox(height: 8),
                if (loading)
                  _bar(176, 34)
                else
                  TweenAnimationBuilder<double>(
                    tween: Tween(
                        begin: 0, end: (dir?.totalBalance ?? 0).toDouble()),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        dir == null ? '–' : rupiahFormat.format(v),
                        style: AppText.display.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                if (loading)
                  _bar(128, 28)
                else
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                            dir == null
                                ? Icons.cloud_off_rounded
                                : Icons.groups_outlined,
                            size: 16,
                            color: AppColors.cream),
                        const SizedBox(width: 4),
                        Text(
                          dir == null
                              ? 'Tarik untuk memuat ulang'
                              : '${dir!.customers.length} nasabah terdaftar',
                          style: AppText.caption.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(8),
        ),
      );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(icon: icon),
          const SizedBox(height: 12),
          Text(title,
              style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
          Text(subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
        ],
      ),
    );
  }
}
