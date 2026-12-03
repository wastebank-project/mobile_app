import 'package:flutter/material.dart';
import 'package:waste_app/domain/waste.dart';
import 'package:waste_app/presentation/page/saving_page/methods/waste/add_waste.dart';
import 'package:waste_app/presentation/page/saving_page/methods/waste/edit_waste.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';

/// "Daftar Jenis Sampah": search, add, edit and delete waste types.
class WasteList extends StatefulWidget {
  const WasteList({super.key});

  @override
  State<WasteList> createState() => _WasteListState();
}

class _WasteListState extends State<WasteList> {
  late Future<List<dynamic>> _future;
  final _search = TextEditingController();
  String _query = '';
  String? _deletingId;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static Future<List<dynamic>> _load() async {
    final list = [...await Waste().getWaste()];
    list.sort((a, b) =>
        '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()));
    return list;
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

  static List<String> _names(List<dynamic> types) =>
      [for (final t in types) '${t['name']}'];

  Future<void> _add(List<dynamic> types) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddWaste(existingNames: _names(types))),
    );
    if (mounted) _refresh();
  }

  Future<void> _edit(dynamic waste, List<dynamic> types) async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditWaste(
          sampah: Map<String, dynamic>.from(waste as Map),
          existingNames: _names(types),
        ),
      ),
    );
    if (updated != null && mounted) _refresh();
  }

  Future<void> _actions(dynamic waste, List<dynamic> types) async {
    final action = await showAppSheet<String>(
      context,
      title: '${waste['name']}',
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetAction(
              icon: Icons.edit_outlined,
              title: 'Ubah nama atau harga',
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            _SheetAction(
              icon: Icons.delete_outline_rounded,
              title: 'Hapus jenis sampah',
              color: AppColors.errorDark,
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'edit') await _edit(waste, types);
    if (action == 'delete') await _delete(waste);
  }

  Future<void> _delete(dynamic waste) async {
    final name = '${waste['name']}';
    final confirmed = await showAppSheet<bool>(
      context,
      title: 'Hapus $name?',
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Jenis ini tidak bisa dipilih lagi saat nasabah menabung. '
              'Tindakan ini tidak bisa dibatalkan.',
              style: AppText.body
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: appSecondaryButton(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: appPrimaryButton(color: AppColors.errorDark),
                    child: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingId = '${waste['id']}');
    String message;
    try {
      await Waste().deleteWaste('${waste['id']}');
      message = '$name dihapus';
    } catch (_) {
      message = 'Gagal menghapus $name. Coba lagi.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: AppText.body.copyWith(color: Colors.white)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ));
    await _refresh();
    if (mounted) setState(() => _deletingId = null);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (context, snap) {
        final types = snap.data ?? const [];
        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: appBar('Jenis Sampah'),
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
                    hint: 'Cari jenis sampah',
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
                  child: _body(snap),
                ),
              ),
            ],
          ),
          floatingActionButton: snap.hasData
              ? FloatingActionButton.extended(
                  onPressed: () => _add(types),
                  backgroundColor: AppColors.brandDark,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  icon: const Icon(Icons.add_rounded),
                  label: Text('Tambah jenis',
                      style: AppText.body.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                )
              : null,
        );
      },
    );
  }

  Widget _scroll(List<Widget> children) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 96),
        children: children,
      );

  Widget _body(AsyncSnapshot<List<dynamic>> snap) {
    if (snap.connectionState == ConnectionState.waiting) {
      return _scroll([const _ListSkeleton()]);
    }
    if (snap.hasError || !snap.hasData) {
      return _scroll([
        AppCard(
          child: AppStateMessage(
            icon: Icons.cloud_off_rounded,
            color: AppColors.errorDark,
            title: 'Gagal memuat jenis sampah',
            subtitle: 'Periksa koneksi internet lalu coba lagi.',
            cta: 'Coba lagi',
            onCta: _refresh,
          ),
        ),
      ]);
    }

    final types = snap.data!;
    if (types.isEmpty) {
      return _scroll([
        AppCard(
          child: AppStateMessage(
            icon: Icons.recycling_rounded,
            title: 'Belum ada jenis sampah',
            subtitle:
                'Tambahkan jenis sampah dan harganya agar nasabah bisa mulai menabung.',
            cta: 'Tambah jenis sampah',
            onCta: () => _add(types),
          ),
        ),
      ]);
    }

    final q = _query.trim().toLowerCase();
    final shown = q.isEmpty
        ? types
        : types.where((t) => '${t['name']}'.toLowerCase().contains(q)).toList();

    return _scroll([
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 12),
        child: Text(
          q.isEmpty
              ? '${types.length} jenis · harga per ons (100 gram)'
              : '${shown.length} dari ${types.length} jenis',
          style: AppText.caption
              .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
        ),
      ),
      if (shown.isEmpty)
        AppCard(
          child: AppStateMessage(
            icon: Icons.search_off_rounded,
            title: 'Tidak ditemukan',
            subtitle: 'Tidak ada jenis sampah bernama "${_query.trim()}".',
          ),
        )
      else
        AppCard(
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0)
                  Divider(
                      height: 1,
                      indent: 72,
                      color: AppColors.ink.withValues(alpha: 0.06)),
                _WasteRow(
                  waste: shown[i],
                  deleting: _deletingId == '${shown[i]['id']}',
                  onTap: () => _edit(shown[i], types),
                  onMore: () => _actions(shown[i], types),
                ),
              ],
            ],
          ),
        ),
    ]);
  }
}

class _WasteRow extends StatelessWidget {
  const _WasteRow({
    required this.waste,
    required this.deleting,
    required this.onTap,
    required this.onMore,
  });

  final dynamic waste;
  final bool deleting;
  final VoidCallback onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final price = num.tryParse('${waste['pricePer100Gram']}');
    return InkWell(
      onTap: deleting ? null : onTap,
      child: Opacity(
        opacity: deleting ? 0.4 : 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            children: [
              const AppIconTile(icon: Icons.recycling_rounded),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${waste['name']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body,
                    ),
                    Text(
                      price == null
                          ? 'Harga belum diatur'
                          : '${rupiahFormat.format(price * 10)} /kg',
                      style: AppText.caption.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.5),
                          fontFeatures: AppText.tabular),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // The price carries the emphasis.
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: price == null ? '–' : rupiahFormat.format(price)),
                  TextSpan(
                    text: ' /ons',
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                ]),
                style: AppText.body.copyWith(
                    fontWeight: FontWeight.w700, fontFeatures: AppText.tabular),
              ),
              SizedBox(
                width: 48,
                height: 48,
                child: deleting
                    ? const Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.brandDark),
                        ),
                      )
                    : IconButton(
                        onPressed: onMore,
                        tooltip: 'Opsi ${waste['name']}',
                        icon: Icon(Icons.more_vert_rounded,
                            color: AppColors.ink.withValues(alpha: 0.5)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color = AppColors.brandDark,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: AppIconTile(icon: icon, color: color),
      title: Text(title,
          style: AppText.body.copyWith(
              color: color == AppColors.brandDark ? AppColors.ink : color)),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (var i = 0; i < 6; i++) ...[
            if (i > 0) const SizedBox(height: 24),
            const Row(
              children: [
                AppSkeleton(width: 40, height: 40, radius: 12),
                SizedBox(width: 16),
                Expanded(child: AppSkeleton(height: 12)),
                SizedBox(width: 48),
                AppSkeleton(width: 64, height: 12),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
