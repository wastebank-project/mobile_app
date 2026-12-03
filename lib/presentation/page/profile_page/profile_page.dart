import 'package:flutter/material.dart';
import 'package:waste_app/domain/authentication.dart';
import 'package:waste_app/presentation/page/login_page/login_screen.dart';
import 'package:waste_app/presentation/page/profile_page/methods/about.dart';
import 'package:waste_app/presentation/page/profile_page/methods/edit_password.dart';
import 'package:waste_app/presentation/page/profile_page/methods/edit_profile.dart';
import 'package:waste_app/presentation/theme/app_theme.dart';
import 'package:waste_app/presentation/widgets/bottom_navbar.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.username,
    required this.email,
  });
  final String username;
  final String email;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoggingOut = false;

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _logout() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _LogoutSheet(),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await Authentication().logoutUser();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal keluar. Periksa koneksi lalu coba lagi.',
            style: AppText.body.copyWith(color: Colors.white),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.ink,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding:
              EdgeInsets.fromLTRB(24, 16, 24, BottomNavbar.clearance(context)),
          children: [
            const Text('Profil', style: AppText.title),
            const SizedBox(height: 16),
            _ProfileCard(username: widget.username, email: widget.email),
            const SizedBox(height: 32),
            const _SectionLabel('Akun'),
            const SizedBox(height: 12),
            _MenuGroup(children: [
              _MenuTile(
                icon: Icons.person_outline_rounded,
                title: 'Edit profil',
                subtitle: 'Ubah nama dan email',
                onTap: () => _push(EditProfile(
                  username: widget.username,
                  email: widget.email,
                )),
              ),
              _MenuTile(
                icon: Icons.lock_outline_rounded,
                title: 'Ubah password',
                subtitle: 'Perbarui kata sandi',
                onTap: () => _push(const EditPassword(
                  currentPassword: '',
                  newPassword: '',
                  confirmNewPassword: '',
                )),
              ),
            ]),
            const SizedBox(height: 32),
            const _SectionLabel('Lainnya'),
            const SizedBox(height: 12),
            _MenuGroup(children: [
              _MenuTile(
                icon: Icons.info_outline_rounded,
                title: 'Tentang aplikasi',
                subtitle: 'Info dan tim pengembang',
                onTap: () => _push(const AboutScreen()),
              ),
            ]),
            const SizedBox(height: 32),
            _LogoutButton(loading: _isLoggingOut, onTap: _logout),
            const SizedBox(height: 24),
            Center(
              child: Text(
                'WasteApp · Bank sampah digital',
                style: AppText.caption
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.4)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Profile card
// ===========================================================================
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.username, required this.email});
  final String username;
  final String email;

  String get _initials {
    final parts =
        username.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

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
          Positioned(right: 56, bottom: -72, child: _ring(128, 0.06)),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4), width: 4),
                  ),
                  child: Text(
                    _initials,
                    style: AppText.title.copyWith(color: AppColors.brandDark),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title.copyWith(color: Colors.white),
                      ),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                            color: Colors.white.withValues(alpha: 0.8)),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified_user_outlined,
                                size: 16, color: AppColors.cream),
                            const SizedBox(width: 4),
                            Text(
                              'Pengelola bank sampah',
                              style:
                                  AppText.caption.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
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
}

// ===========================================================================
// Menu
// ===========================================================================
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  indent: 80, // aligns with the text, not the icon
                  color: AppColors.ink.withValues(alpha: 0.06),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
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
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.brand.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.brandDark, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption
                        .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded,
                color: AppColors.ink.withValues(alpha: 0.3)),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Logout
// ===========================================================================
class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.loading, required this.onTap});
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Destructive but secondary: tinted, not a solid red block.
    return SizedBox(
      height: 56,
      child: TextButton(
        onPressed: loading ? null : onTap,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.errorDark,
          backgroundColor: AppColors.error.withValues(alpha: 0.08),
          disabledBackgroundColor: AppColors.error.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.error.withValues(alpha: 0.16)),
          ),
          textStyle: AppText.body.copyWith(fontWeight: FontWeight.w700),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: loading
              ? const SizedBox(
                  key: ValueKey('loading'),
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.errorDark),
                )
              : const Row(
                  key: ValueKey('label'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.logout_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Keluar'),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Confirmation in the thumb zone; returns true when the user confirms.
class _LogoutSheet extends StatelessWidget {
  const _LogoutSheet();

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout_rounded,
                    color: AppColors.errorDark, size: 28),
              ),
              const SizedBox(height: 16),
              const Text('Keluar dari akun?', style: AppText.title),
              const SizedBox(height: 4),
              Text(
                'Kamu perlu masuk lagi untuk mengelola tabungan dan nasabah.',
                textAlign: TextAlign.center,
                style: AppText.body
                    .copyWith(color: AppColors.ink.withValues(alpha: 0.6)),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ink,
                          side: BorderSide(
                              color: AppColors.ink.withValues(alpha: 0.16)),
                          textStyle: AppText.body,
                          shape: shape,
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.errorDark,
                          foregroundColor: Colors.white,
                          textStyle: AppText.body,
                          shape: shape,
                        ),
                        child: const Text('Ya, keluar'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
