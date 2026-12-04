import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/sodium_format.dart';
import '../../../domain/usecases/sync_consumptions.dart';
import '../../providers/add_consumption_notifier.dart';
import '../../providers/add_consumption_state.dart';
import '../../providers/server_sync_notifier.dart';
import '../../providers/server_sync_state.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/consumption_tile.dart';
import '../../widgets/form_feedback.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_message.dart';

class ServerSyncScreen extends StatelessWidget {
  const ServerSyncScreen({super.key});

  static Route<void> route(BuildContext context) {
    final notifier = ServerSyncNotifier(
      getServerConsumptions: context.read<GetServerConsumptions>(),
      uploadConsumptions: context.read<UploadConsumptions>(),
      restoreConsumptions: context.read<RestoreConsumptions>(),
    );

    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/server-sync'),
      builder: (_) => ChangeNotifierProvider(create: (_) => notifier..load(), child: const ServerSyncScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ServerSyncNotifier>().state;
    final padding = adaptivePadding(context, base: 20);

    return Scaffold(
      appBar: subpageAppBar('Sinkronisasi Server'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: padding.copyWith(top: 4, bottom: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ServerStatus(status: state.status),
                const SizedBox(height: 14),
                _SyncActions(activeSync: state.activeSync),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: switch (state.status) {
              LoadStatus.loading => ListView(padding: padding.copyWith(top: 0), children: const [_Skeleton()]),
              LoadStatus.error => Center(
                child: SingleChildScrollView(
                  child: StateMessage(
                    icon: Icons.cloud_off_rounded,
                    tone: StateTone.danger,
                    title: 'Gagal Memuat',
                    message: state.errorMessage ?? ServerSyncNotifier.networkErrorText,
                    actionLabel: 'Coba Lagi',
                    onAction: context.read<ServerSyncNotifier>().retry,
                    footnote: 'Catatan tetap tersimpan aman di HP Anda.',
                  ),
                ),
              ),
              LoadStatus.empty => const Center(
                child: SingleChildScrollView(
                  child: StateMessage(
                    icon: Icons.cloud_queue_rounded,
                    title: 'Server Masih Kosong',
                    message: 'Tekan "Kirim ke Server" untuk menyimpan catatan dari perangkat ini.',
                  ),
                ),
              ),
              LoadStatus.success => RefreshIndicator(
                onRefresh: context.read<ServerSyncNotifier>().load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: padding.copyWith(top: 0, bottom: 32),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 2, bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              '${state.items.length} catatan tersimpan di server',
                              key: const Key('serverItemCount'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Total ${formatSodiumMg(state.items.fold<double>(0, (sum, item) => sum + item.sodiumMg))}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    GroupedCard(
                      children: [
                        for (final item in state.items)
                          ConsumptionTile(
                            consumption: item,
                            subtitle: '${formatDayMonth(item.consumedAt)} · ${formatClock(item.consumedAt)}',
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'Catatan dikirim sebagai cadangan agar tidak hilang saat berganti HP. '
                        'Catatan yang sudah ada di HP tidak akan digandakan.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// Kartu status koneksi ke server SodiScan.
class _ServerStatus extends StatelessWidget {
  const _ServerStatus({required this.status});

  final LoadStatus status;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (icon, tileColor, iconColor, label, detail, dot) = switch (status) {
      LoadStatus.loading => (
        Icons.sync_rounded,
        AppColors.navy50,
        AppColors.navy700,
        'Menghubungkan…',
        'Memeriksa koneksi ke server',
        const Color(0xFF8B94A5),
      ),
      LoadStatus.error => (
        Icons.cloud_off_rounded,
        AppColors.dangerSoft,
        AppColors.danger,
        'Tidak terhubung',
        'Server tidak dapat dijangkau',
        const Color(0xFFE04646),
      ),
      LoadStatus.success || LoadStatus.empty => (
        Icons.cloud_done_outlined,
        const Color(0xFFE6F5EC),
        const Color(0xFF137446),
        'Terhubung',
        'Cadangan riwayat konsumsi Anda',
        const Color(0xFF1FA463),
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            IconBadge(icon: icon, color: iconColor, background: tileColor, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status di kanan judul; turun ke baris berikutnya jika tidak muat (teks besar).
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text('Server SodiScan', style: textTheme.titleMedium),
                        Semantics(
                          liveRegion: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  label,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(detail, style: textTheme.bodySmall),
                ],
              ),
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
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(999)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Memuat data dari server...',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: GroupedCard(
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.navy50,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [bar(160, 12), const SizedBox(height: 8), bar(80, 10)],
                        ),
                      ),
                      bar(48, 12),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SyncActions extends StatelessWidget {
  const _SyncActions({required this.activeSync});

  final SyncAction? activeSync;

  bool get isSyncing => activeSync != null;

  Future<void> _run(BuildContext context, {required bool upload}) async {
    final notifier = context.read<ServerSyncNotifier>();
    final home = context.read<AddConsumptionNotifier?>();
    final messenger = ScaffoldMessenger.of(context);

    final message = upload ? await notifier.upload() : await notifier.restore();
    if (message.isEmpty) return;
    if (!upload) await home?.refresh();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    const spinner = ButtonSpinner();
    final isUploading = activeSync == SyncAction.upload;
    final isRestoring = activeSync == SyncAction.restore;
    final upload = FilledButton.icon(
      key: const Key('uploadButton'),
      onPressed: isSyncing ? null : () => _run(context, upload: true),
      icon: isUploading ? spinner : const Icon(Icons.cloud_upload_outlined, size: 19),
      label: Text(isUploading ? 'Mengirim...' : 'Kirim ke Server'),
    );
    final restore = OutlinedButton.icon(
      key: const Key('restoreButton'),
      onPressed: isSyncing ? null : () => _run(context, upload: false),
      icon: isRestoring ? spinner : const Icon(Icons.cloud_download_outlined, size: 19),
      label: Text(isRestoring ? 'Mengambil...' : 'Ambil ke HP'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSyncing) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              key: const Key('syncProgress'),
              semanticsLabel: isUploading ? 'Mengirim catatan ke server' : 'Mengambil catatan dari server',
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (isLargeText(context)) ...[
          upload,
          const SizedBox(height: 12),
          restore,
        ] else
          Row(
            children: [
              Expanded(child: upload),
              const SizedBox(width: 12),
              Expanded(child: restore),
            ],
          ),
      ],
    );
  }
}
