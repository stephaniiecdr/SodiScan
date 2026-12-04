import '../../core/errors/failures.dart';
import '../../core/logging/app_log.dart';
import '../../domain/entities/sync_report.dart';
import '../../domain/usecases/sync_consumptions.dart';
import 'add_consumption_state.dart';
import 'base_notifier.dart';
import 'server_sync_state.dart';

class ServerSyncNotifier extends StateNotifier<ServerSyncState> {
  ServerSyncNotifier({
    required GetServerConsumptions getServerConsumptions,
    required UploadConsumptions uploadConsumptions,
    required RestoreConsumptions restoreConsumptions,
  })  : _getServerConsumptions = getServerConsumptions,
        _uploadConsumptions = uploadConsumptions,
        _restoreConsumptions = restoreConsumptions,
        super(const ServerSyncState());

  static const String _tag = 'Sinkronisasi';
  static const String networkErrorText = 'Tidak dapat terhubung ke server. Pastikan server berjalan lalu coba lagi.';
  static const String formatErrorText = 'Data dari server tidak valid.';

  final GetServerConsumptions _getServerConsumptions;
  final UploadConsumptions _uploadConsumptions;
  final RestoreConsumptions _restoreConsumptions;

  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading, clearError: true));
    try {
      final items = await _getServerConsumptions();
      emit(state.copyWith(status: items.isEmpty ? LoadStatus.empty : LoadStatus.success, items: items));
    } on Exception catch (error) {
      AppLog.w(_tag, 'Data server gagal dimuat', error);
      emit(state.copyWith(status: LoadStatus.error, items: const [], errorMessage: messageFor(error)));
    }
  }

  Future<void> retry() => load();

  Future<String> upload() => _sync(SyncAction.upload, () async {
        final report = await _uploadConsumptions();
        await load();
        if (report.hasFailures) {
          AppLog.w(_tag, 'Upload sebagian gagal: ${report.failed.map((item) => item.id).join(', ')}');
        }
        AppLog.i(_tag, uploadLogSummary(report));
        return uploadMessage(report);
      });

  Future<String> restore() => _sync(SyncAction.restore, () async {
        final report = await _restoreConsumptions();
        AppLog.i(_tag, restoreLogSummary(report));
        return restoreMessage(report);
      });

  static String uploadMessage(UploadReport report) {
    final deleted = report.deleted > 0 ? ' ${report.deleted} catatan yang dihapus juga dihapus dari server.' : '';
    if (!report.hasFailures) return '${report.total} catatan dikirim ke server.$deleted';

    final parts = <String>['${report.successCount} dari ${report.total} catatan dikirim.'];
    if (report.failed.isNotEmpty) {
      final names = report.failed.map((item) => item.productName).take(3).join(', ');
      final more = report.failed.length > 3 ? ', dan lainnya' : '';
      parts.add('${report.failed.length} gagal ($names$more).');
    }
    if (report.failedDeletes > 0) parts.add('${report.failedDeletes} penghapusan belum terkirim.');
    return '${parts.join(' ')}$deleted Tekan "Kirim ke Server" lagi untuk mengulang.';
  }

  /// Ringkasan untuk log: hanya angka. [uploadMessage] berisi nama makanan,
  /// jadi tidak boleh ikut dicatat.
  static String uploadLogSummary(UploadReport report) =>
      'upload: ${report.successCount}/${report.total} terkirim, ${report.failed.length} gagal, '
      '${report.deleted} dihapus, ${report.failedDeletes} hapus gagal';

  static String restoreLogSummary(RestoreReport report) =>
      'restore: ${report.added} baru, ${report.updated} diperbarui, ${report.keptLocal} lokal dipertahankan, '
      '${report.skippedDeleted} dilewati';

  static String restoreMessage(RestoreReport report) {
    final parts = <String>['${report.savedCount} catatan dari server disimpan ke perangkat.'];
    if (report.keptLocal > 0) parts.add('${report.keptLocal} catatan lokal yang lebih baru dipertahankan.');
    if (report.skippedDeleted > 0) {
      parts.add('${report.skippedDeleted} catatan yang sudah Anda hapus tidak dikembalikan.');
    }
    return parts.join(' ');
  }

  Future<String> _sync(SyncAction syncAction, Future<String> Function() action) async {
    if (state.isSyncing) return '';
    emit(state.copyWith(activeSync: syncAction));
    AppLog.i(_tag, 'Mulai ${syncAction.name}');
    try {
      final message = await action();
      AppLog.i(_tag, '${syncAction.name} selesai');
      return message;
    } on Exception catch (error) {
      AppLog.w(_tag, '${syncAction.name} gagal', error);
      return messageFor(error);
    } finally {
      emit(state.copyWith(clearActiveSync: true));
    }
  }

  static String messageFor(Exception error) => error is DataFormatFailure ? formatErrorText : networkErrorText;
}
