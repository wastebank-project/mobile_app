import 'package:flutter/material.dart';
import 'package:waste_app/domain/stock_summary.dart';
import 'package:waste_app/presentation/page/home_page/methods/jual_sampah.dart';
import 'package:waste_app/presentation/page/home_page/methods/riwayat.dart';
import 'package:waste_app/presentation/page/saving_page/methods/saving/saving_waste.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';

/// Stock detail: total, composition (segmented bar) and a ranked list.
class WasteCharts extends StatefulWidget {
  const WasteCharts({super.key});

  @override
  State<WasteCharts> createState() => _WasteChartsState();
}

class _WasteChartsState extends State<WasteCharts> {
  late Future<StockSummary> _future;

  @override
  void initState() {
    super.initState();
    _future = StockSummary.load();
  }

  Future<void> _refresh() async {
    final next = StockSummary.load();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // Rendered by the FutureBuilder.
    }
  }

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        titleSpacing: 0,
        title: const Text('Stok Sampah', style: AppText.title),
      ),
      body: RefreshIndicator(
        color: AppColors.brandDark,
        onRefresh: _refresh,
        child: FutureBuilder<StockSummary>(
          future: _future,
          builder: (context, snapshot) {
            final Widget content;
            if (snapshot.connectionState == ConnectionState.waiting) {
              content = const _Skeleton();
            } else if (snapshot.hasError || !snapshot.hasData) {
              content = _Message(
                icon: Icons.cloud_off_rounded,
                iconColor: AppColors.error,
                title: 'Gagal memuat stok',
                subtitle: 'Periksa koneksi internet lalu coba lagi.',
                cta: 'Coba lagi',
                onCta: _refresh,
              );
            } else if (snapshot.data!.isEmpty) {
              content = _Message(
                icon: Icons.eco_outlined,
                iconColor: AppColors.brand,
                title: 'Belum ada stok sampah',
                subtitle: 'Stok bertambah setiap kali nasabah menabung sampah.',
                cta: 'Tabung sekarang',
                onCta: () => _push(const SavingWasteScreen()),
              );
            } else {
              content = _Loaded(data: snapshot.data!);
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [content],
            );
          },
        ),
      ),
      // Primary actions in the thumb zone.
      bottomNavigationBar: _ActionBar(
        onHistory: () => _push(const WasteHistory()),
        onSell: () => _push(const SellWaste()),
      ),
    );
  }
}

// ===========================================================================
// Loaded state
// ===========================================================================
class _Loaded extends StatelessWidget {
  const _Loaded({required this.data});
  final StockSummary data;

  @override
  Widget build(BuildContext context) {
    final total = data.totalKg;
    final composition = data.composition;
    final maxKg = data.items.first.kg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---- Headline number + composition
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total stok saat ini',
                  style: AppText.caption
                      .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: total),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Text.rich(
                  TextSpan(children: [
                    TextSpan(text: kgFormat.format(v)),
                    TextSpan(
                      text: ' kg',
                      style: AppText.body.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.6)),
                    ),
                  ]),
                  style: AppText.display,
                ),
              ),
              const SizedBox(height: 4),
              Text('dari ${data.items.length} jenis sampah',
                  style: AppText.caption
                      .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
              const SizedBox(height: 24),
              _SegmentedBar(slices: composition, total: total),
              const SizedBox(height: 16),
              // Legend: always present for >= 2 series; identity is never
              // colour alone because each entry carries its name.
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  for (final s in composition)
                    _LegendEntry(color: sliceColor(s.slot), label: s.label),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            const Expanded(
                child: Text('Rincian per jenis', style: AppText.title)),
            Text('Terbanyak',
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
            const SizedBox(width: 4),
            Icon(Icons.arrow_downward_rounded,
                size: 16, color: AppColors.ink.withValues(alpha: 0.6)),
          ],
        ),
        const SizedBox(height: 12),
        // ---- Ranked list: one measure across categories → one hue.
        _Card(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < data.items.length; i++) ...[
                if (i > 0)
                  Divider(
                      height: 1, color: AppColors.ink.withValues(alpha: 0.06)),
                _RankRow(
                  rank: i + 1,
                  item: data.items[i],
                  dotColor: sliceColor(data.slotOf(i)),
                  share: total == 0 ? 0 : data.items[i].kg / total,
                  fraction: maxKg == 0 ? 0 : data.items[i].kg / maxKg,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(24)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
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
      child: child,
    );
  }
}

/// One whole split into parts: no baseline, 2px surface gaps between
/// segments, rounded outer ends.
class _SegmentedBar extends StatelessWidget {
  const _SegmentedBar({required this.slices, required this.total});
  final List<StockSlice> slices;
  final double total;

  static const _gap = 2.0;
  static const _height = 16.0;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      // Left-to-right reveal of the whole bar.
      builder: (_, f, child) => ClipRect(
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: f,
          child: child,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: _height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < slices.length; i++) ...[
                if (i > 0) const SizedBox(width: _gap),
                Expanded(
                  // Flex keeps segments proportional and never overflows;
                  // the minimum of 1 keeps tiny slices visible.
                  flex: (slices[i].kg / total * 1000).round().clamp(1, 1000),
                  child: Tooltip(
                    message:
                        '${slices[i].label}: ${kgFormat.format(slices[i].kg)} kg',
                    triggerMode: TooltipTriggerMode.tap,
                    child: ColoredBox(color: sliceColor(slices[i].slot)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 140),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // Text wears ink, never the series colour.
            style: AppText.caption
                .copyWith(color: AppColors.ink.withValues(alpha: 0.7)),
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.item,
    required this.dotColor,
    required this.share,
    required this.fraction,
  });

  final int rank;
  final StockItem item;
  final Color dotColor;
  final double share; // of total
  final double fraction; // of the largest item, for bar length

  @override
  Widget build(BuildContext context) {
    final pct = (share * 100).round();
    return Semantics(
      label: '${item.name}, ${kgFormat.format(item.kg)} kilogram, $pct persen',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text('$rank',
                  style: AppText.caption.copyWith(
                    color: AppColors.ink.withValues(alpha: 0.4),
                    fontFeatures: AppText.tabular,
                  )),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: dotColor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body.copyWith(
                                color: AppColors.ink.withValues(alpha: 0.8))),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${kgFormat.format(item.kg)} kg',
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppText.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _Bar(fraction: fraction)),
                      SizedBox(
                        width: 48,
                        child: Text(
                          '$pct%',
                          textAlign: TextAlign.right,
                          style: AppText.caption.copyWith(
                            color: AppColors.ink.withValues(alpha: 0.6),
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin single-hue bar: square at the baseline, 4px rounded data end.
class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 8,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, f, __) => FractionallySizedBox(
              widthFactor: f,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.singleSeries,
                  borderRadius: BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// Bottom action bar
// ===========================================================================
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.onHistory, required this.onSell});
  final VoidCallback onHistory;
  final VoidCallback onSell;

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandDark.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: onHistory,
                    icon: const Icon(Icons.receipt_long_outlined, size: 20),
                    label: const Text('Riwayat'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brandDark,
                      backgroundColor: AppColors.brand.withValues(alpha: 0.08),
                      side: BorderSide(
                          color: AppColors.brand.withValues(alpha: 0.24)),
                      textStyle: AppText.body,
                      shape: shape,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: onSell,
                    icon: const Icon(Icons.local_shipping_outlined, size: 20),
                    label: const Text('Jual/Setor'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandDark,
                      foregroundColor: Colors.white,
                      textStyle: AppText.body,
                      shape: shape,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Loading / message states
// ===========================================================================
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(96, 12),
              const SizedBox(height: 12),
              bar(160, 32),
              const SizedBox(height: 32),
              bar(double.infinity, 16),
              const SizedBox(height: 16),
              bar(200, 12),
            ],
          ),
        ),
        const SizedBox(height: 32),
        bar(144, 20),
        const SizedBox(height: 16),
        _Card(
          child: Column(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(height: 24),
                bar(double.infinity, 12),
                const SizedBox(height: 8),
                bar(double.infinity, 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onCta,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onCta;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 32),
          ),
          const SizedBox(height: 16),
          Text(title, style: AppText.title),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppText.body
                .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: onCta,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brandDark,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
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
