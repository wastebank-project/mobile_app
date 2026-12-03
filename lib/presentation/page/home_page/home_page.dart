import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:waste_app/domain/stock_summary.dart';
import 'package:waste_app/presentation/page/home_page/methods/jual_sampah.dart';
import 'package:waste_app/presentation/page/home_page/methods/more_articles.dart';
import 'package:waste_app/presentation/page/home_page/methods/riwayat.dart';
import 'package:waste_app/presentation/page/home_page/methods/waste_charts.dart';
import 'package:waste_app/presentation/page/saving_page/methods/saving/saving_waste.dart';
import 'package:waste_app/presentation/page/waste_detection/waste_detection.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/bottom_navbar.dart';
import 'package:waste_app/presentation/widgets/images_slider.dart';

class _Article {
  const _Article(this.title, this.image, this.url);
  final String title;
  final String image;
  final String url;
}

const _articles = <_Article>[
  _Article(
    'Jenis Sampah yang Didaur Ulang dan Berpotensi Cuan',
    'assets/png/saving_bg1.jpg',
    'https://www.linkedin.com/pulse/8-jenis-sampah-yang-bisa-didaur-ulang-dan-berpotensi-cuan-tanuwijaya/',
  ),
  _Article(
    '7 Jenis Sampah Plastik yang Bisa Didaur Ulang',
    'assets/png/bg2.png',
    'https://infografis.sindonews.com/photo/14035/mengenal-7-jenis-sampah-plastik-yang-bisa-didaur-ulang-1645814962',
  ),
  _Article(
    'Manfaat Daur Ulang Sampah untuk Lingkungan dan Ekonomi',
    'assets/png/saving_bg2.jpg',
    'https://radarjogja.jawapos.com/news/653103476/manfaat-daur-ulang-sampah-untuk-lingkungan-dan-ekonomi',
  ),
  _Article(
    '3 Upaya Daur Ulang Sampah Menjadi Barang Layak Jual',
    'assets/png/saving_bg3.jpg',
    'https://dlh.semarangkota.go.id/3-upaya-daur-ulang-sampah-menjadi-barang-layak-jual/',
  ),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.username});
  final String username;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<StockSummary> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadStock();
  }

  Future<StockSummary> _loadStock() => StockSummary.load();

  Future<void> _refresh() async {
    final next = _loadStock();
    // Block body: an arrow here would return the Future to setState,
    // which throws in debug mode.
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // Error state is rendered by the FutureBuilder.
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Selamat pagi 👋';
    if (hour < 15) return 'Selamat siang 👋';
    if (hour < 19) return 'Selamat sore 👋';
    return 'Selamat malam 👋';
  }

  /// Opens [page]; with [reload], refreshes stock afterwards (deposits and
  /// sales change it).
  Future<void> _push(Widget page, {bool reload = false}) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (reload && mounted) _refresh();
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
          child: FutureBuilder<StockSummary>(
            future: _future,
            builder: (context, snapshot) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                // Bottom padding clears the floating nav bar + scan button.
                padding: EdgeInsets.fromLTRB(
                    0, 16, 0, BottomNavbar.clearance(context)),
                children: [
                  _padded(_header()),
                  const SizedBox(height: 24),
                  _padded(_HeroCard(snapshot: snapshot)),
                  const SizedBox(height: 24),
                  _padded(_quickActions()),
                  const SizedBox(height: 32),
                  _padded(_sectionHeader(
                    'Stok Sampah',
                    action: 'Detail',
                    onTap: () => _push(const WasteCharts()),
                  )),
                  const SizedBox(height: 12),
                  _padded(_StockCard(
                    snapshot: snapshot,
                    onRetry: _refresh,
                    onOpen: () => _push(const WasteCharts()),
                    onDeposit: () =>
                        _push(const SavingWasteScreen(), reload: true),
                  )),
                  const SizedBox(height: 32),
                  _padded(_sectionHeader(
                    'Artikel',
                    action: 'Lihat semua',
                    onTap: () => _push(const MoreArticles()),
                  )),
                  const SizedBox(height: 12),
                  _articleList(),
                  const SizedBox(height: 32),
                  _padded(_sectionHeader('Galeri')),
                  const SizedBox(height: 12),
                  _padded(const ImageSlider()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _padded(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: child,
      );

  // ---------------------------------------------------------------- Header
  Widget _header() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.brand.withValues(alpha: 0.2)),
          ),
          child: Image.asset('assets/png/Logo only.png'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
              ),
              Text(
                widget.username,
                style: AppText.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------- Quick actions
  Widget _quickActions() {
    final actions = [
      (Icons.qr_code_scanner_rounded, 'Deteksi', const WasteDetection()),
      (Icons.savings_outlined, 'Tabung', const SavingWasteScreen()),
      (Icons.local_shipping_outlined, 'Jual/Setor', const SellWaste()),
      (Icons.receipt_long_outlined, 'Riwayat', const WasteHistory()),
    ];
    return Row(
      children: [
        for (final (icon, label, page) in actions)
          Expanded(
            child: _QuickAction(
              icon: icon,
              label: label,
              onTap: () => _push(page, reload: true),
            ),
          ),
      ],
    );
  }

  Widget _sectionHeader(String title, {String? action, VoidCallback? onTap}) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppText.title)),
        if (action != null)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              // Keeps a 44pt-tall tap target around a small label.
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                children: [
                  Text(action,
                      style:
                          AppText.caption.copyWith(color: AppColors.brandDark)),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 16, color: AppColors.brandDark),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // -------------------------------------------------------------- Articles
  Widget _articleList() {
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: _articles.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, i) => _ArticleCard(
          article: _articles[i],
          onTap: () => _openArticle(_articles[i]),
        ),
      ),
    );
  }

  Future<void> _openArticle(_Article article) async {
    final ok = await launchUrl(Uri.parse(article.url),
        mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka artikel')),
      );
    }
  }
}

// ===========================================================================
// Hero: the one number the operator should notice first — total stock.
// ===========================================================================
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.snapshot});
  final AsyncSnapshot<StockSummary> snapshot;

  @override
  Widget build(BuildContext context) {
    final data = snapshot.data;
    final loading = snapshot.connectionState == ConnectionState.waiting;
    final top = (data == null || data.isEmpty) ? null : data.items.first;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandDark, Color(0xff2E8B57)],
        ),
        boxShadow: [
          // Tinted, soft shadow — matches the card hue instead of grey.
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.28),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative glow rings.
          Positioned(
            right: -40,
            top: -40,
            child: _ring(160, 0.08),
          ),
          Positioned(
            right: 40,
            bottom: -64,
            child: _ring(128, 0.06),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.recycling_rounded,
                          color: AppColors.cream, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Total stok sampah',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                            color: Colors.white.withValues(alpha: 0.8)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (loading)
                  _skeletonLine(width: 160, height: 34)
                else
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: data?.totalKg ?? 0),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Text.rich(
                      TextSpan(children: [
                        TextSpan(text: data == null ? '–' : kgFormat.format(v)),
                        if (data != null)
                          TextSpan(
                            text: ' kg',
                            style: AppText.body.copyWith(
                                color: Colors.white.withValues(alpha: 0.8)),
                          ),
                      ]),
                      style: AppText.display.copyWith(color: Colors.white),
                    ),
                  ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (loading) ...[
                      _skeletonLine(width: 96, height: 28),
                      _skeletonLine(width: 128, height: 28),
                    ] else if (data != null && !data.isEmpty) ...[
                      _chip(Icons.category_outlined,
                          '${data.items.length} jenis'),
                      _chip(
                          Icons.trending_up_rounded, 'Terbanyak: ${top!.name}'),
                    ] else if (snapshot.hasError)
                      _chip(Icons.cloud_off_rounded, 'Tarik untuk memuat ulang')
                    else
                      _chip(Icons.eco_outlined, 'Belum ada stok'),
                  ],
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

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.cream),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _skeletonLine({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

// ===========================================================================
// Quick action tile
// ===========================================================================
class _QuickAction extends StatelessWidget {
  const _QuickAction(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: AppColors.brand.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandDark.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(icon, color: AppColors.brandDark, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppText.caption
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.8)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Stock card: donut + legend, with loading / error / empty states.
// ===========================================================================
class _StockCard extends StatelessWidget {
  const _StockCard({
    required this.snapshot,
    required this.onRetry,
    required this.onOpen,
    required this.onDeposit,
  });

  final AsyncSnapshot<StockSummary> snapshot;
  final Future<void> Function() onRetry;
  final VoidCallback onOpen;
  final VoidCallback onDeposit;

  static const _maxLegend = 3;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (snapshot.connectionState == ConnectionState.waiting) {
      child = _loading();
    } else if (snapshot.hasError || !snapshot.hasData) {
      child = _message(
        icon: Icons.cloud_off_rounded,
        iconColor: AppColors.error,
        title: 'Gagal memuat stok',
        subtitle: 'Periksa koneksi internet lalu coba lagi.',
        cta: 'Coba lagi',
        onCta: onRetry,
      );
    } else if (snapshot.data!.isEmpty) {
      child = _message(
        icon: Icons.eco_outlined,
        iconColor: AppColors.brand,
        title: 'Belum ada stok sampah',
        subtitle: 'Mulai catat tabungan sampah nasabah pertama kamu.',
        cta: 'Tabung sekarang',
        onCta: onDeposit,
      );
    } else {
      child = _content(snapshot.data!);
    }

    return Container(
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
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: child,
        ),
      ),
    );
  }

  Widget _content(StockSummary data) {
    final total = data.totalKg;
    final legend = data.items.take(_maxLegend).toList();
    final rest = data.items.length - legend.length;

    return InkWell(
      key: const ValueKey('content'),
      onTap: onOpen,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      startDegreeOffset: -90,
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: [
                        for (final slice in data.composition)
                          PieChartSectionData(
                            value: slice.kg,
                            color: sliceColor(slice.slot),
                            radius: 16,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${data.items.length}',
                          style: AppText.title.copyWith(fontFeatures: const [
                            FontFeature.tabularFigures()
                          ])),
                      Text('jenis',
                          style: AppText.caption.copyWith(
                              color: AppColors.ink.withValues(alpha: 0.6))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < legend.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _legendRow(legend[i], sliceColor(data.slotOf(i)), total),
                  ],
                  if (rest > 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      '+$rest jenis lainnya',
                      style: AppText.caption.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.6)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendRow(StockItem item, Color color, double total) {
    final pct = total == 0 ? 0 : (item.kg / total * 100).round();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
              ),
              // Value carries the emphasis, not the label.
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: '${kgFormat.format(item.kg)} kg'),
                  TextSpan(
                    text: '  $pct%',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink.withValues(alpha: 0.5),
                    ),
                  ),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _loading() {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
          ),
        );
    return Padding(
      key: const ValueKey('loading'),
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.ink.withValues(alpha: 0.06), width: 16),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < _maxLegend; i++) ...[
                  if (i > 0) const SizedBox(height: 16),
                  bar(math.max(64, 140 - i * 24).toDouble(), 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _message({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String cta,
    required VoidCallback onCta,
  }) {
    return Padding(
      key: ValueKey(title),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 28),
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
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
              child:
                  Text(cta, style: AppText.body.copyWith(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// Article card
// ===========================================================================
class _ArticleCard extends StatelessWidget {
  const _ArticleCard({required this.article, required this.onTap});
  final _Article article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 248,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: AppColors.brandDark,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(article.image, fit: BoxFit.cover),
                // Scrim keeps the title legible on any photo.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.3, 1],
                      colors: [
                        Colors.transparent,
                        AppColors.ink.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 16,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text('Artikel',
                        style: AppText.caption
                            .copyWith(color: AppColors.brandDark)),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          article.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.north_east_rounded,
                          size: 16, color: Colors.white.withValues(alpha: 0.8)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
