import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../providers/app_lock_notifier.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  late final AppLockNotifier _notifier = context.read<AppLockNotifier>();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _notifier.onBackground, onShow: _notifier.onForeground);
    _notifier.addListener(_showUnlockedMessage);
  }

  @override
  void dispose() {
    _notifier.removeListener(_showUnlockedMessage);
    _lifecycle.dispose();
    super.dispose();
  }

  void _showUnlockedMessage() {
    final message = _notifier.message;
    if (!_notifier.isUnlocked || message == null) return;
    _notifier.clearMessage();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockNotifier>();

    return Stack(
      children: [
        Visibility(visible: lock.isUnlocked, maintainState: true, child: widget.child),
        if (!lock.isUnlocked) const Positioned.fill(child: LockScreen()),
      ],
    );
  }
}

class LockScreen extends StatelessWidget {
  const LockScreen({super.key});

  static const String defaultMessage = 'Verifikasi identitas Anda untuk melihat catatan natrium harian.';

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockNotifier>();
    final textTheme = Theme.of(context).textTheme;
    final isBusy = lock.status == AppLockStatus.checking || lock.status == AppLockStatus.authenticating;
    final message = lock.message;

    const onDark = Colors.white;

    return Material(
      color: AppColors.navy950,
      child: Stack(
        children: [
          // Lingkaran tipis dekoratif di belakang ikon kunci.
          Positioned.fill(
            child: IgnorePointer(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (size, top, alpha) in [(520.0, 0.18, 0.04), (360.0, 0.24, 0.06)])
                      Positioned(
                        top: constraints.maxHeight * top,
                        left: (constraints.maxWidth - size) / 2,
                        child: Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: onDark.withValues(alpha: alpha)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                        children: [
                          const SizedBox(height: 48),
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: onDark.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: onDark.withValues(alpha: 0.15)),
                            ),
                            child: const Icon(Icons.lock_outline_rounded, size: 42, color: onDark),
                          ),
                          const SizedBox(height: 30),
                          Semantics(
                            header: true,
                            child: Text(
                              'SodiScan Terkunci',
                              style: textTheme.headlineSmall?.copyWith(color: onDark, fontSize: 24),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            defaultMessage,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(color: onDark.withValues(alpha: 0.7), height: 1.5),
                          ),
                          if (message != null) ...[
                            const SizedBox(height: 20),
                            Semantics(
                              liveRegion: true,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE04646).withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                ),
                                child: Text(
                                  message,
                                  key: const Key('lockMessage'),
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFFFFB0B0),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 56),
                          if (isBusy)
                            Column(
                              children: [
                                const CircularProgressIndicator(color: onDark),
                                const SizedBox(height: 14),
                                Text(
                                  'Menunggu autentikasi...',
                                  style: textTheme.bodyMedium?.copyWith(color: onDark.withValues(alpha: 0.85)),
                                ),
                              ],
                            )
                          else
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                key: const Key('unlockButton'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: onDark,
                                  foregroundColor: AppColors.navy900,
                                ),
                                onPressed: lock.unlock,
                                icon: const Icon(Icons.fingerprint_rounded, size: 20),
                                label: const Text('Buka Kunci'),
                              ),
                            ),
                          const SizedBox(height: 14),
                          Text(
                            'Sidik jari, wajah, atau PIN perangkat',
                            style: textTheme.bodySmall?.copyWith(color: onDark.withValues(alpha: 0.6)),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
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
