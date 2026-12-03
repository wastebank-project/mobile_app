import 'package:flutter/material.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/app_ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _features = [
    (
      Icons.qr_code_scanner_rounded,
      'Deteksi sampah dengan AI',
      'Kenali jenis dan jumlah sampah dari foto memakai object detection.',
    ),
    (
      Icons.savings_outlined,
      'Pencatatan tabungan',
      'Catat setoran nasabah, harga per jenis, dan saldo secara otomatis.',
    ),
    (
      Icons.lightbulb_outline_rounded,
      'Rekomendasi daur ulang',
      'Ide pengolahan untuk setiap jenis sampah yang terdeteksi.',
    ),
  ];

  static const _team = [
    _Member('Faishal Yusuf', 'Mobile Developer', 'Flutter',
        'assets/png/faishal.jpg', Icons.phone_android_rounded),
    _Member('Sofviyah Aprilliani', 'Machine Learning', 'YOLOv8 · TFLite',
        'assets/png/sofvi.jpg', Icons.psychology_outlined),
    _Member('Ikhwan Nashir', 'Backend Developer', 'Node.js · Express',
        'assets/png/ikhwan.jpg', Icons.dns_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: appBar('Tentang Aplikasi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          const _Hero(),
          const SizedBox(height: 32),
          const _SectionTitle('Fitur utama'),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < _features.length; i++) ...[
                  if (i > 0)
                    Divider(
                        height: 1,
                        indent: 72,
                        color: AppColors.ink.withValues(alpha: 0.06)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppIconTile(icon: _features[i].$1),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_features[i].$2, style: AppText.body),
                              Text(
                                _features[i].$3,
                                style: AppText.caption.copyWith(
                                    color:
                                        AppColors.ink.withValues(alpha: 0.6)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          const _SectionTitle('Tim pengembang'),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < _team.length; i++) ...[
                  if (i > 0)
                    Divider(
                        height: 1,
                        indent: 88,
                        color: AppColors.ink.withValues(alpha: 0.06)),
                  _MemberRow(member: _team[i]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            '© 2024 Rancang Bangun Aplikasi Bank Sampah berbasis Mobile '
            'Menggunakan Metode Object Detection',
            textAlign: TextAlign.center,
            style: AppText.caption
                .copyWith(color: AppColors.ink.withValues(alpha: 0.4)),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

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
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Image.asset('assets/png/Logo only.png'),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('WasteApp',
                              style:
                                  AppText.title.copyWith(color: Colors.white)),
                          Text('Bank sampah digital',
                              style: AppText.caption.copyWith(
                                  color: Colors.white.withValues(alpha: 0.8))),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Membantu pengelola bank sampah menjaga lingkungan lewat '
                  'deteksi sampah berbasis AI dan pencatatan transaksi yang '
                  'rapi.',
                  style: AppText.body
                      .copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          text.toUpperCase(),
          style: AppText.caption.copyWith(
            color: AppColors.ink.withValues(alpha: 0.5),
            letterSpacing: 1,
          ),
        ),
      );
}

class _Member {
  const _Member(this.name, this.role, this.stack, this.photo, this.icon);
  final String name;
  final String role;
  final String stack;
  final String photo;
  final IconData icon;
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});
  final _Member member;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.brand.withValues(alpha: 0.4), width: 2),
            ),
            child: ClipOval(
              child: Image.asset(
                member.photo,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.6), // keep faces in frame
                // Decode the large portrait at thumbnail size.
                cacheWidth: (52 * dpr).round(),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: AppText.body),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(member.icon, size: 16, color: AppColors.brandDark),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        member.role,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                            color: AppColors.brandDark,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                Text(member.stack,
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.5))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
