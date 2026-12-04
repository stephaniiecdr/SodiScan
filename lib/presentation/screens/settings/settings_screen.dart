import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/sodium_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/risk_status.dart';
import '../../../domain/repositories/settings_repository.dart';
import '../../../domain/services/device_authenticator.dart';
import '../../../domain/services/notification_service.dart';
import '../../providers/settings_notifier.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/risk_status_badge.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_message.dart';
import '../logs/log_screen.dart';
import 'daily_limit_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route(BuildContext context) {
    final notifier = SettingsNotifier(
      settingsRepository: context.read<SettingsRepository>(),
      authenticator: context.read<DeviceAuthenticator>(),
      notificationService: context.read<NotificationService>(),
    );

    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/settings'),
      builder: (_) => ChangeNotifierProvider(create: (_) => notifier..load(), child: const SettingsScreen()),
    );
  }

  Future<void> _run(BuildContext context, Future<String?> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = await action();
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editDailyLimit(BuildContext context, int current) async {
    final notifier = context.read<SettingsNotifier>();
    final value = await showDailyLimitDialog(context, current: current);
    if (value == null || !context.mounted) return;
    await _run(context, () => notifier.setDailyLimit(value));
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<SettingsNotifier>();
    final settings = notifier.settings;
    const switchPadding = EdgeInsets.only(left: 16, right: 12, top: 8, bottom: 8);

    return Scaffold(
      appBar: subpageAppBar('Pengaturan'),
      body: notifier.isLoading
          ? const Center(child: CircularProgressIndicator())
          : settings == null
          ? Center(
              child: SingleChildScrollView(
                child: StateMessage(
                  icon: Icons.error_outline_rounded,
                  tone: StateTone.danger,
                  title: 'Terjadi Kesalahan',
                  message: notifier.errorMessage ?? SettingsNotifier.loadErrorText,
                  actionLabel: 'Coba Lagi',
                  onAction: notifier.load,
                ),
              ),
            )
          : ListView(
              padding: adaptivePadding(context, base: 20).copyWith(top: 4, bottom: 40),
              children: [
                if (notifier.isBusy)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: const LinearProgressIndicator(
                        key: Key('settingsBusy'),
                        semanticsLabel: 'Menyimpan pengaturan',
                      ),
                    ),
                  ),
                _DailyLimitCard(
                  limitMg: settings.dailyLimitMg,
                  onTap: notifier.isBusy ? null : () => _editDailyLimit(context, settings.dailyLimitMg),
                ),
                const SizedBox(height: 26),
                const GroupLabel('Notifikasi & Keamanan'),
                GroupedCard(
                  children: [
                    SwitchListTile(
                      key: const Key('sodiumAlertSwitch'),
                      contentPadding: switchPadding,
                      secondary: const IconBadge(icon: Icons.notifications_active_outlined),
                      title: const Text('Peringatan Natrium'),
                      subtitle: const Text(
                        'Notifikasi saat total natrium hari ini mencapai Mendekati Batas atau Bahaya.',
                      ),
                      value: settings.sodiumAlertsEnabled,
                      onChanged: notifier.isBusy
                          ? null
                          : (value) => _run(context, () => notifier.setSodiumAlerts(value)),
                    ),
                    SwitchListTile(
                      key: const Key('appLockSwitch'),
                      contentPadding: switchPadding,
                      secondary: const IconBadge(icon: Icons.fingerprint_rounded),
                      title: const Text('Kunci Aplikasi'),
                      subtitle: const Text(
                        'Minta sidik jari, wajah, atau PIN HP setiap aplikasi dibuka atau kembali dari latar belakang.',
                      ),
                      value: settings.appLockEnabled,
                      onChanged: notifier.isBusy ? null : (value) => _run(context, () => notifier.setAppLock(value)),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                const GroupLabel('Lainnya'),
                GroupedCard(
                  children: [
                    ListTile(
                      key: const Key('openLogsTile'),
                      leading: const IconBadge(icon: Icons.receipt_long_outlined),
                      title: const Text('Log Aplikasi'),
                      subtitle: const Text('Lihat dan salin catatan aktivitas serta error.'),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.chevron),
                      onTap: () => Navigator.of(context).push(LogScreen.route(context)),
                    ),
                    const ListTile(
                      leading: IconBadge(icon: Icons.info_outline_rounded),
                      title: Text('Tentang SodiScan'),
                      subtitle: Text('Data natrium dari Open Food Facts dan label Informasi Nilai Gizi kemasan.'),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// Kartu target harian: angka target, tombol Ubah, dan batang ambang Aman / Mendekati / Bahaya.
class _DailyLimitCard extends StatelessWidget {
  const _DailyLimitCard({required this.limitMg, required this.onTap});

  final int limitMg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final warnAt = (limitMg * nearLimitRatio).round();
    final nearShare = ((1 - nearLimitRatio) * 100).round();
    final safeShare = (nearLimitRatio * 100).round();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('dailyLimitTile'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconBadge(icon: Icons.track_changes_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Target Natrium Harian',
                          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '$limitMg',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4),
                              ),
                              TextSpan(
                                text: ' mg per hari',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          style: const TextStyle(color: AppColors.navy900),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ExcludeSemantics(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        'Ubah',
                        style: textTheme.labelLarge?.copyWith(fontSize: 13, color: AppColors.navy800),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: safeShare,
                          child: ColoredBox(color: riskStatusSolid(RiskStatus.safe)),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          flex: nearShare,
                          child: ColoredBox(color: riskStatusSolid(RiskStatus.nearLimit)),
                        ),
                        const SizedBox(width: 3),
                        Expanded(flex: 14, child: ColoredBox(color: riskStatusSolid(RiskStatus.danger))),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text('Aman ≤ $warnAt', style: textTheme.labelSmall?.copyWith(color: AppColors.muted)),
                  Text('Mendekati > $warnAt', style: textTheme.labelSmall?.copyWith(color: AppColors.muted)),
                  Text('Bahaya > $limitMg', style: textTheme.labelSmall?.copyWith(color: AppColors.muted)),
                ],
              ),
              const SizedBox(height: 6),
              Text('Status Mendekati Batas dan Bahaya mengikuti target ini.', style: textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
