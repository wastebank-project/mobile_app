import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:waste_app/domain/waste.dart';
import 'package:waste_app/presentation/page/saving_page/methods/saving/saving_waste.dart';
import 'package:waste_app/presentation/page/saving_page/methods/waste/add_waste.dart';
import 'package:waste_app/presentation/page/saving_page/methods/waste/waste_list.dart';
import 'package:waste_app/presentation/page/waste_detection/waste_detection.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/bottom_navbar.dart';

final _rupiah =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

/// "Tabung" tab: start a deposit, and see/manage waste types and prices.
class SavingPageScreen extends StatefulWidget {
  const SavingPageScreen({super.key});

  @override
  State<SavingPageScreen> createState() => _SavingPageScreenState();
}

class _SavingPageScreenState extends State<SavingPageScreen> {
  static const _previewCount = 4;

  late Future<List<dynamic>> _types;

  @override
  void initState() {
    super.initState();
    _types = Waste().getWaste();
  }

  Future<void> _reload() async {
    final next = Waste().getWaste();
    setState(() {
      _types = next;
    });
    try {
      await next;
    } catch (_) {
      // Rendered by the FutureBuilder.
    }
  }

  /// Opens [page]; reloads prices afterwards since they may have changed.
  Future<void> _open(Widget page, {bool reload = false}) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (reload && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.brandDark,
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
                24, 16, 24, BottomNavbar.clearance(context)),
            children: [
              const Text('Tabung', style: AppText.title),
              Text(
                'Catat tabungan sampah nasabah dan atur harga sampah.',
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
              ),
              const SizedBox(height: 16),
              _DepositCard(onTap: () => _open(const SavingWasteScreen())),
              const SizedBox(height: 16),
              _DetectHint(onTap: () => _open(const WasteDetection())),
              const SizedBox(height: 32),
              Row(
                children: [
                  const Expanded(
                    child: Text('Jenis & harga sampah', style: AppText.title),
                  ),
                  InkWell(
                    onTap: () => _open(const WasteList(), reload: true),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 12),
                      child: Row(
                        children: [
                          Text('Kelola',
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
              FutureBuilder<List<dynamic>>(
                future: _types,
                builder: (context, snap) {
                  final Widget child;
                  if (snap.connectionState == ConnectionState.waiting) {
                    child = const _PriceSkeleton(rows: _previewCount);
                  } else if (snap.hasError || !snap.hasData) {
                    child = _PriceMessage(
                      icon: Icons.cloud_off_rounded,
                      color: AppColors.errorDark,
                      title: 'Gagal memuat harga',
                      subtitle: 'Periksa koneksi internet lalu coba lagi.',
                      cta: 'Coba lagi',
                      onCta: _reload,
                    );
                  } else if (snap.data!.isEmpty) {
                    child = _PriceMessage(
                      icon: Icons.recycling_rounded,
                      color: AppColors.brandDark,
                      title: 'Belum ada jenis sampah',
                      subtitle:
                          'Tambahkan jenis sampah dan harganya agar nasabah bisa mulai menabung.',
                      cta: 'Tambah jenis sampah',
                      onCta: () => _open(const AddWaste(), reload: true),
                    );
                  } else {
                    child = _PriceList(
                      types: snap.data!,
                      max: _previewCount,
                      onSeeAll: () => _open(const WasteList(), reload: true),
                    );
                  }
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: child,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Primary action: start a deposit
// ===========================================================================
class _DepositCard extends StatelessWidget {
  const _DepositCard({required this.onTap});
  final VoidCallback onTap;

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
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(right: -40, top: -48, child: _ring(160, 0.08)),
              Positioned(right: 48, bottom: -72, child: _ring(128, 0.06)),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.savings_outlined,
                          color: AppColors.cream, size: 24),
                    ),
                    const SizedBox(height: 16),
                    Text('Menabung sampah',
                        style: AppText.title.copyWith(color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(
                      'Catat setoran sampah nasabah, saldonya langsung bertambah.',
                      style: AppText.body
                          .copyWith(color: Colors.white.withValues(alpha: 0.8)),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Mulai menabung',
                              style: AppText.body.copyWith(
                                  color: AppColors.brandDark,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded,
                              color: AppColors.brandDark, size: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
}

/// Links to detection for when the type of waste is unclear.
class _DetectHint extends StatelessWidget {
  const _DetectHint({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const _IconTile(icon: Icons.qr_code_scanner_rounded),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Belum yakin jenisnya?', style: AppText.body),
                    Text(
                      'Deteksi sampah pakai kamera',
                      style: AppText.caption.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.6)),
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
    );
  }
}

// ===========================================================================
// Price preview
// ===========================================================================
class _PriceList extends StatelessWidget {
  const _PriceList({
    required this.types,
    required this.max,
    required this.onSeeAll,
  });

  final List<dynamic> types;
  final int max;
  final VoidCallback onSeeAll;

  static String _price(dynamic raw) {
    final v = num.tryParse('$raw');
    return v == null ? '–' : _rupiah.format(v);
  }

  @override
  Widget build(BuildContext context) {
    final shown = types.take(max).toList();
    final rest = types.length - shown.length;
    return _Card(
      key: const ValueKey('list'),
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0)
              Divider(
                  height: 1,
                  indent: 72,
                  color: AppColors.ink.withValues(alpha: 0.06)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 24, 12),
              child: Row(
                children: [
                  const _IconTile(icon: Icons.recycling_rounded),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      '${shown[i]['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.8)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Value carries the emphasis.
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: _price(shown[i]['pricePer100Gram'])),
                      TextSpan(
                        text: ' /ons',
                        style: AppText.caption.copyWith(
                            color: AppColors.ink.withValues(alpha: 0.6)),
                      ),
                    ]),
                    style: AppText.body.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (rest > 0) ...[
            Divider(height: 1, color: AppColors.ink.withValues(alpha: 0.06)),
            InkWell(
              onTap: onSeeAll,
              child: SizedBox(
                height: 48,
                child: Center(
                  child: Text(
                    'Lihat $rest jenis lainnya',
                    style: AppText.caption.copyWith(
                        color: AppColors.brandDark,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceSkeleton extends StatelessWidget {
  const _PriceSkeleton({required this.rows});
  final int rows;

  @override
  Widget build(BuildContext context) {
    Widget box(double w, double h, double r) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(r),
          ),
        );
    return _Card(
      key: const ValueKey('skeleton'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 24, 12),
        child: Column(
          children: [
            for (var i = 0; i < rows; i++) ...[
              if (i > 0) const SizedBox(height: 24),
              Row(
                children: [
                  box(40, 40, 12),
                  const SizedBox(width: 16),
                  box(120, 12, 8),
                  const Spacer(),
                  box(64, 12, 8),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriceMessage extends StatelessWidget {
  const _PriceMessage({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onCta,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onCta;

  @override
  Widget build(BuildContext context) {
    return _Card(
      key: ValueKey(title),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppText.caption
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 44,
              child: FilledButton(
                onPressed: onCta,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandDark,
                  foregroundColor: Colors.white,
                  textStyle: AppText.body,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(cta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Shared bits
// ===========================================================================
class _Card extends StatelessWidget {
  const _Card({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppColors.brandDark, size: 20),
    );
  }
}
