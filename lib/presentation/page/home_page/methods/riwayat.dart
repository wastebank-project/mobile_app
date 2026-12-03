import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:waste_app/domain/waste.dart';
import 'package:waste_app/presentation/page/home_page/methods/jual_sampah.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';

final _kg = NumberFormat('#,##0.##', 'id_ID');
String _kgText(num v) => '${_kg.format(v)} kg';

String _fmt(String pattern, DateTime d) {
  try {
    return DateFormat(pattern, 'id_ID').format(d);
  } catch (_) {
    // Locale data not loaded (e.g. in tests): fall back to the default.
    return DateFormat(pattern).format(d);
  }
}

/// One record of waste leaving the bank.
class _Sale {
  const _Sale(this.typeName, this.kg, this.date, this.note);
  final String typeName;
  final double kg;
  final DateTime? date;
  final String note;
}

enum _Period {
  all('Semua'),
  month('Bulan ini'),
  week('7 hari');

  const _Period(this.label);
  final String label;

  bool contains(DateTime? d, DateTime now) {
    if (this == all) return true;
    if (d == null) return false;
    if (this == month) return d.year == now.year && d.month == now.month;
    final start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    return !d.isBefore(start);
  }
}

/// "Riwayat Penjualan": waste sold / handed over, grouped by day.
class WasteHistory extends StatefulWidget {
  const WasteHistory({super.key});

  @override
  State<WasteHistory> createState() => _WasteHistoryState();
}

class _WasteHistoryState extends State<WasteHistory> {
  late Future<List<_Sale>> _future;
  _Period _period = _Period.all;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  static Future<List<_Sale>> _load() async {
    final api = Waste();
    final results = await Future.wait([api.getSellStock(), api.getWaste()]);
    final names = <String, String>{
      for (final t in results[1]) '${t['id']}': '${t['name']}',
    };
    final sales = [
      for (final s in results[0])
        _Sale(
          names['${s['wasteTypeId']}'] ?? 'Jenis terhapus',
          num.tryParse('${s['amount']}')?.toDouble() ?? 0,
          DateTime.tryParse('${s['date']}')?.toLocal(),
          '${s['note'] ?? ''}'.trim(),
        ),
    ];
    // Newest first; undated records last.
    sales.sort((a, b) {
      if (a.date == null) return b.date == null ? 0 : 1;
      if (b.date == null) return -1;
      return b.date!.compareTo(a.date!);
    });
    return sales;
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // Rendered by the FutureBuilder.
    }
  }

  Future<void> _sell() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const SellWaste()));
    if (mounted) _refresh();
  }

  void _showDetail(_Sale s) {
    showAppSheet<void>(
      context,
      title: s.typeName,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Jumlah keluar',
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6))),
            Text(_kgText(s.kg),
                style: AppText.display.copyWith(color: AppColors.brandDark)),
            const SizedBox(height: 16),
            Divider(height: 1, color: AppColors.ink.withValues(alpha: 0.06)),
            const SizedBox(height: 16),
            for (final (label, value) in [
              if (s.date != null) ...[
                ('Tanggal', _fmt('EEEE, d MMMM yyyy', s.date!)),
                ('Waktu', _fmt('HH:mm', s.date!)),
              ],
              ('Catatan', s.note.isEmpty ? '–' : s.note),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: AppText.body.copyWith(
                            color: AppColors.ink.withValues(alpha: 0.6))),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(value,
                          textAlign: TextAlign.right,
                          style: AppText.body
                              .copyWith(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              style: appSecondaryButton(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Riwayat Penjualan', actions: [
        IconButton(
          onPressed: _sell,
          tooltip: 'Catat penjualan',
          icon: const Icon(Icons.add_rounded, color: AppColors.brandDark),
        ),
        const SizedBox(width: 8),
      ]),
      body: RefreshIndicator(
        color: AppColors.brandDark,
        onRefresh: _refresh,
        child: FutureBuilder<List<_Sale>>(
          future: _future,
          builder: (context, snap) {
            final children = <Widget>[];
            if (snap.connectionState == ConnectionState.waiting) {
              children.add(const _Skeleton());
            } else if (snap.hasError || !snap.hasData) {
              children.add(AppCard(
                child: AppStateMessage(
                  icon: Icons.cloud_off_rounded,
                  color: AppColors.errorDark,
                  title: 'Gagal memuat riwayat',
                  subtitle: 'Periksa koneksi internet lalu coba lagi.',
                  cta: 'Coba lagi',
                  onCta: _refresh,
                ),
              ));
            } else if (snap.data!.isEmpty) {
              children.add(AppCard(
                child: AppStateMessage(
                  icon: Icons.local_shipping_outlined,
                  title: 'Belum ada penjualan',
                  subtitle:
                      'Sampah yang dijual atau disetor ke pengepul akan tercatat di sini.',
                  cta: 'Catat penjualan',
                  onCta: _sell,
                ),
              ));
            } else {
              children.addAll(_content(snap.data!));
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: children,
            );
          },
        ),
      ),
    );
  }

  List<Widget> _content(List<_Sale> all) {
    final now = DateTime.now();
    final sales = all.where((s) => _period.contains(s.date, now)).toList();
    final totalKg = sales.fold<double>(0, (sum, s) => sum + s.kg);

    // Type with the most kg in the period.
    final byType = <String, double>{};
    for (final s in sales) {
      byType[s.typeName] = (byType[s.typeName] ?? 0) + s.kg;
    }
    final top = byType.entries.isEmpty
        ? null
        : byType.entries.reduce((a, b) => a.value >= b.value ? a : b).key;

    // Group by calendar day, keeping the newest-first order.
    final groups = <String, List<_Sale>>{};
    for (final s in sales) {
      groups.putIfAbsent(_dayLabel(s.date, now), () => []).add(s);
    }

    return [
      Row(
        children: [
          for (final p in _Period.values) ...[
            AppPill(
              label: p.label,
              selected: p == _period,
              onTap: () => setState(() => _period = p),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
      const SizedBox(height: 16),
      _SummaryCard(
        period: _period,
        totalKg: totalKg,
        count: sales.length,
        topType: top,
      ),
      const SizedBox(height: 32),
      if (sales.isEmpty)
        AppCard(
          child: AppStateMessage(
            icon: Icons.event_busy_outlined,
            title: 'Tidak ada penjualan',
            subtitle: 'Belum ada sampah keluar pada periode ini.',
            cta: 'Lihat semua',
            onCta: () => setState(() => _period = _Period.all),
          ),
        ),
      for (final entry in groups.entries) ...[
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(entry.key,
                    style: AppText.caption.copyWith(
                        color: AppColors.ink.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w700)),
              ),
              Text(
                _kgText(entry.value.fold<double>(0, (s, e) => s + e.kg)),
                style: AppText.caption.copyWith(
                    color: AppColors.ink.withValues(alpha: 0.6),
                    fontFeatures: AppText.tabular),
              ),
            ],
          ),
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
                _SaleRow(
                  sale: entry.value[i],
                  onTap: () => _showDetail(entry.value[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    ];
  }

  static String _dayLabel(DateTime? d, DateTime now) {
    if (d == null) return 'Tanpa tanggal';
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return _fmt(d.year == now.year ? 'EEEE, d MMM' : 'EEEE, d MMM yyyy', d);
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.period,
    required this.totalKg,
    required this.count,
    required this.topType,
  });

  final _Period period;
  final double totalKg;
  final int count;
  final String? topType;

  @override
  Widget build(BuildContext context) {
    final label = switch (period) {
      _Period.all => 'Total sampah keluar',
      _Period.month => 'Sampah keluar bulan ini',
      _Period.week => 'Sampah keluar 7 hari terakhir',
    };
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
          Positioned(
            right: -40,
            top: -48,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppText.body
                        .copyWith(color: Colors.white.withValues(alpha: 0.8))),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: totalKg),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(_kgText(v),
                        style: AppText.display.copyWith(color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(Icons.receipt_long_outlined, '$count transaksi'),
                    if (topType != null)
                      _chip(Icons.star_outline_rounded, 'Terbanyak: $topType'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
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
            Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: Colors.white)),
            ),
          ],
        ),
      );
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale, required this.onTap});
  final _Sale sale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.ink.withValues(alpha: 0.5);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const AppIconTile(icon: Icons.local_shipping_outlined),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sale.typeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body),
                  Text(
                    sale.note.isEmpty ? 'Tanpa catatan' : sale.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _kgText(sale.kg),
                  style: AppText.body.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppText.tabular),
                ),
                if (sale.date != null)
                  Text(_fmt('HH:mm', sale.date!),
                      style: AppText.caption.copyWith(
                          color: muted, fontFeatures: AppText.tabular)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            AppSkeleton(width: 72, height: 40, radius: 20),
            SizedBox(width: 8),
            AppSkeleton(width: 96, height: 40, radius: 20),
            SizedBox(width: 8),
            AppSkeleton(width: 72, height: 40, radius: 20),
          ],
        ),
        const SizedBox(height: 16),
        const AppSkeleton(height: 152, radius: 24),
        const SizedBox(height: 32),
        const AppSkeleton(width: 96, height: 12),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(height: 24),
                const Row(
                  children: [
                    AppSkeleton(width: 40, height: 40, radius: 12),
                    SizedBox(width: 16),
                    Expanded(child: AppSkeleton(height: 12)),
                    SizedBox(width: 48),
                    AppSkeleton(width: 56, height: 12),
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
