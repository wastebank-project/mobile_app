import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:waste_app/domain/network.dart';

const _primaryGreen = Color(0xFF7FB77E);
const _darkGreen = Color(0xff0A6847);
const _errorRed = Color(0xffE66776);

/// "Tidak ada koneksi internet" dialog, shown automatically by
/// [NetworkAwareClient] whenever a request fails for lack of connection.
class NoInternetDialog extends StatefulWidget {
  const NoInternetDialog({super.key});

  /// Attached to MaterialApp so the dialog can open from outside the widget tree.
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static bool _isShowing = false;

  /// Opens the dialog unless one is already visible (several requests often
  /// fail at once, e.g. a page that loads 3 lists).
  static void show() {
    final context = navigatorKey.currentContext;
    if (_isShowing || context == null) return;
    _isShowing = true;
    // A loading overlay from the failed request would sit above the dialog.
    EasyLoading.dismiss();

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, __, ___) => const NoInternetDialog(),
      transitionBuilder: (_, animation, __, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<NoInternetDialog> createState() => _NoInternetDialogState();
}

enum _Status { offline, checking, stillOffline, online }

class _NoInternetDialogState extends State<NoInternetDialog> {
  _Status _status = _Status.offline;

  @override
  void dispose() {
    // Reset however the route goes away (button, barrier tap, back, removal).
    NoInternetDialog._isShowing = false;
    super.dispose();
  }

  Future<void> _retry() async {
    setState(() => _status = _Status.checking);
    final connected = await hasInternetConnection();
    if (!mounted) return;
    setState(() => _status = connected ? _Status.online : _Status.stillOffline);
    if (connected) {
      await Future.delayed(const Duration(milliseconds: 1100));
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = _status == _Status.online;
    final checking = _status == _Status.checking;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 320,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: _darkGreen.withValues(alpha: 0.12),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StatusIcon(online: online),
              const SizedBox(height: 24),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  online
                      ? 'Koneksi tersambung kembali'
                      : NoInternetException.message,
                  key: ValueKey(online),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                online
                    ? 'Silakan ulangi aksi Anda.'
                    : 'Periksa WiFi atau data seluler Anda, lalu coba lagi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Colors.black87.withValues(alpha: 0.6),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: _status == _Status.stillOffline
                    ? const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'Masih belum terhubung',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: _errorRed,
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: (checking || online) ? null : _retry,
                  style: TextButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    disabledBackgroundColor: _primaryGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: checking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          online ? 'Tersambung' : 'Coba Lagi',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black54,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Tutup',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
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

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.online});

  final bool online;

  @override
  Widget build(BuildContext context) {
    final color = online ? _darkGreen : _errorRed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, anim) =>
            ScaleTransition(scale: anim, child: child),
        child: Icon(
          online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
          key: ValueKey(online),
          size: 40,
          color: color,
        ),
      ),
    );
  }
}
