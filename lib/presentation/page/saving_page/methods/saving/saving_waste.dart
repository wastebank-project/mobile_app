import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:waste_app/domain/customers.dart';
import 'package:waste_app/domain/waste.dart';
import 'package:waste_app/domain/yolo_service_tflite.dart';
import 'package:waste_app/presentation/page/customers_page/methods/new_customers/new_customers.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';
import 'package:waste_app/presentation/widgets/success_screen.dart';
import 'package:waste_app/presentation/widgets/zoomable_view.dart';
import 'package:waste_app/tflite/yolo_bounding_box.dart';

/// A waste type with its price per 100 g (one "ons").
class _WasteType {
  const _WasteType(this.id, this.name, this.pricePerOns);
  final String id;
  final String name;
  final num pricePerOns;

  /// Price for [kg] kilograms (1 kg = 10 ons).
  double priceFor(double kg) => pricePerOns * kg * 10;
}

/// One row of the deposit.
class _Line {
  _WasteType? type;
  final TextEditingController kg = TextEditingController();

  double get weight =>
      double.tryParse(kg.text.trim().replaceAll(',', '.')) ?? 0;
  double get subtotal => type?.priceFor(weight) ?? 0;
  bool get isBlank => type == null && kg.text.trim().isEmpty;
  bool get isValid => type != null && weight > 0;
}

class SavingWasteScreen extends StatefulWidget {
  const SavingWasteScreen({super.key, this.initialCustomer});

  /// Pre-selects a customer, e.g. right after registering them.
  final String? initialCustomer;

  @override
  State<SavingWasteScreen> createState() => _SavingWasteScreenState();
}

class _SavingWasteScreenState extends State<SavingWasteScreen> {
  final YOLOService _yolo = YOLOService();
  final ImagePicker _picker = ImagePicker();

  // Reference data
  List<String> _customers = [];
  List<_WasteType> _types = [];
  bool _loadingData = true;
  String? _loadError;

  // Form
  String? _customer;
  DateTime _date = DateTime.now();
  final List<_Line> _lines = [_Line()];
  bool _showErrors = false;
  bool _submitting = false;
  String? _submitError;

  // Photo-assisted entry
  File? _photo;
  Size? _photoSize;
  List<YOLOPrediction> _predictions = [];
  bool _detecting = false;
  String? _detectNote;

  @override
  void initState() {
    super.initState();
    _customer = widget.initialCustomer;
    _loadData();
  }

  @override
  void dispose() {
    for (final l in _lines) {
      l.kg.dispose();
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loadingData = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        Customer().getCustomer(),
        Waste().getWaste(),
      ]);
      if (!mounted) return;
      setState(() {
        _customers = [for (final c in results[0]) '${c['name']}']..sort();
        _types = [
          for (final t in results[1])
            _WasteType('${t['id']}', '${t['name']}',
                num.tryParse('${t['pricePer100Gram']}') ?? 0),
        ]..sort((a, b) => a.name.compareTo(b.name));
        _loadingData = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingData = false;
        _loadError = 'Data nasabah dan jenis sampah gagal dimuat.';
      });
    }
  }

  // ------------------------------------------------------------ Totals
  List<_Line> get _validLines => _lines.where((l) => l.isValid).toList();
  double get _totalKg => _validLines.fold(0, (s, l) => s + l.weight);
  double get _totalRp => _validLines.fold(0, (s, l) => s + l.subtotal);

  // ------------------------------------------------------------ Lines
  void _addLine([_WasteType? type]) {
    setState(() => _lines.add(_Line()..type = type));
  }

  void _removeLine(int i) {
    setState(() {
      _lines.removeAt(i).kg.dispose();
      if (_lines.isEmpty) _lines.add(_Line());
    });
  }

  // ------------------------------------------------------------ Pickers
  Future<void> _pickCustomer() async {
    final picked = await showAppSheet<String>(
      context,
      title: 'Pilih nasabah',
      tall: true,
      builder: (ctx) => _CustomerPicker(
        customers: _customers,
        selected: _customer,
        onRegister: () => Navigator.pop(ctx, _registerSentinel),
      ),
    );
    if (picked == null || !mounted) return;
    if (picked == _registerSentinel) {
      final name = await Navigator.push<String>(
        context,
        MaterialPageRoute(
            builder: (_) => const NewCustomerScreen(returnName: true)),
      );
      if (name == null || !mounted) return;
      await _loadData();
      setState(() => _customer = name);
      return;
    }
    setState(() => _customer = picked);
  }

  static const _registerSentinel = '\u0000register';

  Future<void> _pickType(_Line line) async {
    final taken = {
      for (final l in _lines)
        if (l != line && l.type != null) l.type!.id
    };
    final picked = await showAppSheet<_WasteType>(
      context,
      title: 'Pilih jenis sampah',
      tall: true,
      builder: (ctx) => _TypePicker(
        types: _types,
        selected: line.type,
        taken: taken,
      ),
    );
    if (picked != null && mounted) setState(() => line.type = picked);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme:
              Theme.of(ctx).colorScheme.copyWith(primary: AppColors.brandDark),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  // ------------------------------------------------------------ Photo
  Future<void> _detectFromPhoto() async {
    final source = await showAppSheet<ImageSource>(
      context,
      title: 'Isi otomatis dari foto',
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetOption(
              icon: Icons.photo_camera_outlined,
              title: 'Ambil foto',
              subtitle: 'Gunakan kamera',
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            _SheetOption(
              icon: Icons.photo_library_outlined,
              title: 'Pilih dari galeri',
              subtitle: 'Gunakan foto yang sudah ada',
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final XFile? picked;
    try {
      picked = await _picker.pickImage(source: source);
    } catch (_) {
      _snack(
          'Tidak dapat membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}. Periksa izin aplikasi.');
      return;
    }
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    setState(() {
      _photo = file;
      _photoSize = null;
      _predictions = [];
      _detecting = true;
      _detectNote = null;
    });

    try {
      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      final frame = await codec.getNextFrame();
      final size =
          Size(frame.image.width.toDouble(), frame.image.height.toDouble());
      frame.image.dispose();
      codec.dispose();
      await WidgetsBinding.instance.endOfFrame;
      final predictions = await _yolo.detectTrash(file);
      if (!mounted) return;
      _applyDetections(predictions, size);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _detecting = false;
        _detectNote = 'Foto tidak dapat dianalisis. Isi jenis sampah manual.';
      });
    }
  }

  void _applyDetections(List<YOLOPrediction> predictions, Size size) {
    final labels = {for (final p in predictions) p.label};
    final added = <String>[];
    final unknown = <String>[];

    for (final label in labels) {
      final match = _types.where(
          (t) => t.name.toLowerCase().trim() == label.toLowerCase().trim());
      if (match.isEmpty) {
        unknown.add(label);
        continue;
      }
      final type = match.first;
      if (_lines.any((l) => l.type?.id == type.id)) continue;
      final blank = _lines.where((l) => l.isBlank);
      if (blank.isNotEmpty) {
        blank.first.type = type;
      } else {
        _lines.add(_Line()..type = type);
      }
      added.add(type.name);
    }

    setState(() {
      _photoSize = size;
      _predictions = predictions;
      _detecting = false;
      if (predictions.isEmpty) {
        _detectNote = 'Tidak ada sampah terdeteksi. Isi jenis sampah manual.';
      } else {
        final parts = <String>[
          if (added.isNotEmpty)
            '${added.length} jenis ditambahkan. Isi beratnya di bawah.',
          if (added.isEmpty && unknown.isEmpty) 'Jenis sudah ada di daftar.',
          if (unknown.isNotEmpty)
            '${unknown.join(', ')} belum terdaftar sebagai jenis sampah.',
        ];
        _detectNote = parts.join(' ');
      }
    });
  }

  // ------------------------------------------------------------ Submit
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _showErrors = true;
      _submitError = null;
    });

    final half = _lines.where((l) => !l.isBlank && !l.isValid);
    if (_customer == null) {
      setState(() => _submitError = 'Pilih nasabah terlebih dahulu.');
      return;
    }
    if (half.isNotEmpty) {
      setState(() =>
          _submitError = 'Lengkapi jenis dan berat pada setiap baris sampah.');
      return;
    }
    if (_validLines.isEmpty) {
      setState(() => _submitError = 'Tambahkan minimal satu jenis sampah.');
      return;
    }

    final lines = _validLines;
    final name = _customer!;
    final dateText = DateFormat('dd/MM/yyyy').format(_date);
    final totalRp = _totalRp;
    final totalKg = _totalKg;

    setState(() => _submitting = true);
    try {
      final response = await http.post(
        Uri.parse('${dotenv.env['BASE_URL_BACKEND']}/tabung'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'date': dateText,
          'deposits': [
            for (final l in lines)
              {'wasteTypeId': l.type!.id, 'amount': l.weight},
          ],
        }),
      );
      if (!mounted) return;
      // NOTE: 500 is treated as success to match the previous behaviour
      // of this screen; confirm with the backend whether that is intended.
      if (response.statusCode == 201 || response.statusCode == 500) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (ctx) => SuccessScreen(
              title: 'Berhasil menabung!',
              message: 'Tabungan $name sudah tercatat dan saldonya bertambah.',
              highlightLabel: 'Total tabungan',
              highlight: rupiahFormat.format(totalRp),
              rows: [
                ('Nasabah', name),
                ('Tanggal', _displayDate(_date)),
                for (final l in lines)
                  (l.type!.name, '${kgFormat.format(l.weight)} kg'),
                ('Total berat', '${kgFormat.format(totalKg)} kg'),
              ],
              primaryLabel: 'Selesai',
              onPrimary: () => Navigator.pop(ctx),
              secondaryLabel: 'Tabung lagi',
              onSecondary: () => Navigator.pushReplacement(
                ctx,
                MaterialPageRoute(builder: (_) => const SavingWasteScreen()),
              ),
            ),
          ),
        );
      } else {
        setState(() {
          _submitting = false;
          _submitError = 'Gagal menyimpan tabungan. Coba lagi.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = 'Tidak dapat terhubung ke server. Periksa koneksi.';
      });
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: AppText.body.copyWith(color: Colors.white)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ));
  }

  // ------------------------------------------------------------ Build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Menabung Sampah'),
      body: _loadingData
          ? const _FormSkeleton()
          : _loadError != null
              ? Center(
                  child: AppStateMessage(
                    icon: Icons.cloud_off_rounded,
                    color: AppColors.errorDark,
                    title: 'Gagal memuat data',
                    subtitle: '$_loadError Periksa koneksi lalu coba lagi.',
                    cta: 'Coba lagi',
                    onCta: _loadData,
                  ),
                )
              : _form(),
      bottomNavigationBar:
          _loadingData || _loadError != null ? null : _summaryBar(),
    );
  }

  Widget _form() {
    final customerMissing = _showErrors && _customer == null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        const _StepLabel(number: 1, text: 'Nasabah & tanggal'),
        const SizedBox(height: 12),
        AppCard(
          borderColor: customerMissing ? AppColors.errorDark : null,
          child: Column(
            children: [
              _RowTile(
                leading: _customer == null
                    ? AppIconTile(
                        icon: Icons.person_outline_rounded,
                        color: customerMissing
                            ? AppColors.errorDark
                            : AppColors.brandDark,
                      )
                    : AppAvatar(name: _customer!),
                title: _customer ?? 'Pilih nasabah',
                subtitle: _customer == null
                    ? '${_customers.length} nasabah terdaftar'
                    : 'Ketuk untuk mengganti',
                muted: _customer == null,
                onTap: _pickCustomer,
              ),
              Divider(
                  height: 1,
                  indent: 72,
                  color: AppColors.ink.withValues(alpha: 0.06)),
              _RowTile(
                leading: const AppIconTile(icon: Icons.event_outlined),
                title: _displayDate(_date),
                subtitle: _isToday(_date) ? 'Hari ini' : 'Tanggal setor',
                onTap: _pickDate,
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        const _StepLabel(number: 2, text: 'Sampah yang disetor'),
        const SizedBox(height: 12),
        _photoCard(),
        const SizedBox(height: 12),
        for (var i = 0; i < _lines.length; i++) ...[
          _LineCard(
            key: ObjectKey(_lines[i]),
            line: _lines[i],
            showErrors: _showErrors,
            canRemove: _lines.length > 1 || !_lines[i].isBlank,
            onPickType: () => _pickType(_lines[i]),
            onRemove: () => _removeLine(i),
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          onPressed: _lines.length >= _types.length ? null : _addLine,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Tambah jenis sampah'),
          style: appSecondaryButton(),
        ),
        if (_submitError != null) ...[
          const SizedBox(height: 24),
          AppErrorBanner(message: _submitError!),
        ],
      ],
    );
  }

  Widget _photoCard() {
    if (_photo == null) {
      return AppCard(
        onTap: _detectFromPhoto,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const AppIconTile(icon: Icons.document_scanner_outlined),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Isi otomatis dari foto', style: AppText.body),
                  Text(
                    'AI mengenali jenis sampah, kamu cukup isi beratnya',
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: AppColors.ink.withValues(alpha: 0.3)),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: _detecting
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              ZoomableImageView(imageFile: _photo!)),
                    ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 72,
                height: 72,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(_photo!, fit: BoxFit.fill),
                    if (_photoSize != null && _predictions.isNotEmpty)
                      LayoutBuilder(
                        builder: (_, c) => CustomPaint(
                          painter: BoundingBoxPainter(
                              _predictions, _photoSize!, c.biggest),
                        ),
                      ),
                    if (_detecting)
                      ColoredBox(
                        color: AppColors.ink.withValues(alpha: 0.5),
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.cream),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _detecting ? 'Menganalisis foto…' : 'Hasil deteksi',
                  style: AppText.body,
                ),
                const SizedBox(height: 4),
                if (!_detecting && _detectNote != null)
                  Text(
                    _detectNote!,
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                if (!_detecting)
                  TextButton.icon(
                    onPressed: _detectFromPhoto,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Foto ulang'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.brandDark,
                      textStyle:
                          AppText.caption.copyWith(fontWeight: FontWeight.w700),
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 44),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryBar() {
    final count = _validLines.length;
    return AppBottomBar(
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 0
                      ? 'Total'
                      : 'Total · ${kgFormat.format(_totalKg)} kg',
                  style: AppText.caption
                      .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    rupiahFormat.format(_totalRp),
                    style: AppText.title.copyWith(
                      color: AppColors.brandDark,
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 160,
            child: FilledButton(
              onPressed: _submitting || _detecting ? null : _submit,
              style: appPrimaryButton(),
              child:
                  _submitting ? const AppButtonSpinner() : const Text('Tabung'),
            ),
          ),
        ],
      ),
    );
  }
}

String _displayDate(DateTime d) {
  try {
    return DateFormat('EEEE, d MMM yyyy', 'id_ID').format(d);
  } catch (_) {
    return DateFormat('dd/MM/yyyy').format(d);
  }
}

bool _isToday(DateTime d) {
  final now = DateTime.now();
  return d.year == now.year && d.month == now.month && d.day == now.day;
}

// ===========================================================================
// Pieces
// ===========================================================================
class _StepLabel extends StatelessWidget {
  const _StepLabel({required this.number, required this.text});
  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.brandDark,
            shape: BoxShape.circle,
          ),
          child: Text('$number',
              style: AppText.caption
                  .copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Text(text, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.muted = false,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                      color: muted
                          ? AppColors.ink.withValues(alpha: 0.6)
                          : AppColors.ink,
                    ),
                  ),
                  Text(subtitle,
                      style: AppText.caption.copyWith(
                          color: AppColors.ink.withValues(alpha: 0.5))),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: AppColors.ink.withValues(alpha: 0.3)),
          ],
        ),
      ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({
    super.key,
    required this.line,
    required this.showErrors,
    required this.canRemove,
    required this.onPickType,
    required this.onRemove,
    required this.onChanged,
  });

  final _Line line;
  final bool showErrors;
  final bool canRemove;
  final VoidCallback onPickType;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final typeMissing = showErrors && line.type == null && !line.isBlank;
    final weightMissing = showErrors && line.type != null && line.weight <= 0;

    return AppCard(
      borderColor: typeMissing || weightMissing ? AppColors.errorDark : null,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onPickType,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        AppIconTile(
                          icon: Icons.recycling_rounded,
                          color: typeMissing
                              ? AppColors.errorDark
                              : AppColors.brandDark,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.type?.name ?? 'Pilih jenis sampah',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body.copyWith(
                                  color: line.type == null
                                      ? AppColors.ink.withValues(alpha: 0.6)
                                      : AppColors.ink,
                                ),
                              ),
                              Text(
                                line.type == null
                                    ? (typeMissing
                                        ? 'Jenis sampah wajib dipilih'
                                        : 'Ketuk untuk memilih')
                                    : '${rupiahFormat.format(line.type!.pricePerOns)}/ons',
                                style: AppText.caption.copyWith(
                                  color: typeMissing
                                      ? AppColors.errorDark
                                      : AppColors.ink.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.expand_more_rounded,
                            color: AppColors.ink.withValues(alpha: 0.4)),
                      ],
                    ),
                  ),
                ),
              ),
              if (canRemove)
                IconButton(
                  onPressed: onRemove,
                  tooltip: 'Hapus baris',
                  icon: Icon(Icons.delete_outline_rounded,
                      color: AppColors.ink.withValues(alpha: 0.4)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 136,
                child: TextField(
                  controller: line.kg,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,4}([.,]\d{0,2})?')),
                  ],
                  onChanged: (_) => onChanged(),
                  style: AppText.body.copyWith(fontFeatures: AppText.tabular),
                  cursorColor: AppColors.brandDark,
                  decoration: appInputDecoration(
                    hint: 'Berat',
                    suffixText: 'kg',
                    icon: Icons.scale_outlined,
                  ).copyWith(
                    errorText: weightMissing ? 'Isi berat' : null,
                    isDense: true,
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Subtotal',
                        style: AppText.caption.copyWith(
                            color: AppColors.ink.withValues(alpha: 0.5))),
                    Text(
                      rupiahFormat.format(line.subtotal),
                      style: AppText.body.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomerPicker extends StatefulWidget {
  const _CustomerPicker({
    required this.customers,
    required this.selected,
    required this.onRegister,
  });

  final List<String> customers;
  final String? selected;
  final VoidCallback onRegister;

  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase().trim();
    final results = q.isEmpty
        ? widget.customers
        : widget.customers.where((c) => c.toLowerCase().contains(q)).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: TextField(
            autofocus: widget.customers.length > 8,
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
              for (final c in results)
                ListTile(
                  onTap: () => Navigator.pop(context, c),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  leading: AppAvatar(name: c),
                  title: Text(c, style: AppText.body),
                  trailing: c == widget.selected
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppColors.brandDark)
                      : null,
                ),
              if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    q.isEmpty
                        ? 'Belum ada nasabah terdaftar.'
                        : 'Tidak ada nasabah bernama "$_query".',
                    textAlign: TextAlign.center,
                    style: AppText.body
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                ),
              ListTile(
                onTap: widget.onRegister,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                leading: const AppIconTile(icon: Icons.person_add_alt_rounded),
                title: Text('Daftarkan nasabah baru',
                    style: AppText.body.copyWith(color: AppColors.brandDark)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TypePicker extends StatelessWidget {
  const _TypePicker({
    required this.types,
    required this.selected,
    required this.taken,
  });

  final List<_WasteType> types;
  final _WasteType? selected;
  final Set<String> taken;

  @override
  Widget build(BuildContext context) {
    if (types.isEmpty) {
      return const AppStateMessage(
        icon: Icons.recycling_rounded,
        title: 'Belum ada jenis sampah',
        subtitle: 'Tambahkan jenis sampah di menu Tabung › Kelola.',
      );
    }
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      children: [
        for (final t in types)
          ListTile(
            enabled: !taken.contains(t.id),
            onTap: () => Navigator.pop(context, t),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: AppIconTile(
              icon: Icons.recycling_rounded,
              color: taken.contains(t.id)
                  ? AppColors.ink.withValues(alpha: 0.3)
                  : AppColors.brandDark,
            ),
            title: Text(t.name, style: AppText.body),
            subtitle: Text(
              taken.contains(t.id)
                  ? 'Sudah dipilih di baris lain'
                  : '${rupiahFormat.format(t.pricePerOns)}/ons · ${rupiahFormat.format(t.priceFor(1))}/kg',
              style: AppText.caption
                  .copyWith(color: AppColors.ink.withValues(alpha: 0.5)),
            ),
            trailing: selected?.id == t.id
                ? const Icon(Icons.check_circle_rounded,
                    color: AppColors.brandDark)
                : null,
          ),
      ],
    );
  }
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({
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
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: AppIconTile(icon: icon),
      title: Text(title, style: AppText.body),
      subtitle: Text(subtitle,
          style: AppText.caption
              .copyWith(color: AppColors.ink.withValues(alpha: 0.5))),
    );
  }
}

class _FormSkeleton extends StatelessWidget {
  const _FormSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        AppSkeleton(width: 160, height: 16),
        SizedBox(height: 12),
        AppSkeleton(height: 144, radius: 24),
        SizedBox(height: 32),
        AppSkeleton(width: 180, height: 16),
        SizedBox(height: 12),
        AppSkeleton(height: 72, radius: 24),
        SizedBox(height: 12),
        AppSkeleton(height: 136, radius: 24),
      ],
    );
  }
}
