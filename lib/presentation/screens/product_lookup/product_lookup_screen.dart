import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/usecases/get_product_by_barcode.dart';
import '../../../domain/usecases/record_consumption.dart';
import '../../providers/manual_entry_draft.dart';
import '../../providers/product_lookup_notifier.dart';
import '../../providers/product_lookup_state.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_message.dart';
import 'barcode_search_form.dart';
import 'portion_form.dart';
import 'product_info_card.dart';

class ProductLookupScreen extends StatelessWidget {
  const ProductLookupScreen({super.key, this.initialBarcode});

  final String? initialBarcode;

  static Route<LookupResult> route(BuildContext context, {String? initialBarcode}) {
    final getProductByBarcode = context.read<GetProductByBarcode>();
    final recordConsumption = context.read<RecordConsumption>();

    return MaterialPageRoute<LookupResult>(
      settings: const RouteSettings(name: '/product-lookup'),
      builder: (_) => ChangeNotifierProvider(
        create: (_) {
          final notifier = ProductLookupNotifier(
            getProductByBarcode: getProductByBarcode,
            recordConsumption: recordConsumption,
          );
          if (initialBarcode != null) notifier.search(initialBarcode);
          return notifier;
        },
        child: ProductLookupScreen(initialBarcode: initialBarcode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProductLookupNotifier>().state;

    final searchForm = BarcodeSearchForm(initialBarcode: initialBarcode);

    return Scaffold(
      appBar: subpageAppBar('Cari Produk'),
      body: isExpandedWidth(context)
          ? TwoPaneLayout(
              key: const Key('lookupTwoPane'),
              primary: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [searchForm],
              ),
              secondary: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [_LookupResult(state: state)],
              ),
            )
          // Kolom pencarian menempel di atas; hasil produk digulir di bawahnya.
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(padding: adaptivePadding(context, base: 20).copyWith(top: 4, bottom: 16), child: searchForm),
                Expanded(
                  child: ListView(
                    padding: adaptivePadding(context, base: 20).copyWith(top: 4, bottom: 32),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [_LookupResult(state: state)],
                  ),
                ),
              ],
            ),
    );
  }
}

class _LookupResult extends StatelessWidget {
  const _LookupResult({required this.state});

  final ProductLookupState state;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      LookupStatus.idle => const StateMessage(
        icon: Icons.qr_code_scanner_rounded,
        title: 'Cari Produk Kemasan',
        message: 'Ketik kode barcode atau tekan ikon kamera untuk memindai kemasan.',
      ),
      LookupStatus.loading => const _LoadingSkeleton(),
      LookupStatus.empty => StateMessage(
        icon: Icons.search_off_rounded,
        tone: StateTone.warning,
        title: state.product == null ? 'Produk Tidak Ditemukan' : 'Data Natrium Tidak Tersedia',
        message: '${state.message} Gunakan Input Manual untuk mencatat konsumsi.',
        actionLabel: 'Input Manual',
        actionIcon: Icons.edit_note_rounded,
        onAction: () => _openManualEntry(context),
      ),
      LookupStatus.error => StateMessage(
        icon: Icons.wifi_off_rounded,
        tone: StateTone.danger,
        title: 'Terjadi Kesalahan',
        message: state.message ?? ProductLookupNotifier.networkErrorText,
        actionLabel: 'Coba Lagi',
        onAction: context.read<ProductLookupNotifier>().retry,
        secondaryActionLabel: 'Input Manual',
        onSecondaryAction: () => _openManualEntry(context),
      ),
      LookupStatus.success => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductInfoCard(product: state.product!),
          const SizedBox(height: 24),
          PortionForm(key: ValueKey(state.product!.barcode), product: state.product!),
        ],
      ),
    };
  }

  /// Kembali ke Beranda dan minta form Input Manual dibuka dengan nama produk dan barcode yang sudah diketahui.
  void _openManualEntry(BuildContext context) {
    Navigator.of(context).pop(LookupResult.manualEntry(state.manualEntryDraft));
  }
}

/// Kerangka kartu produk saat pencarian berjalan.
class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(999)),
    );

    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.navy50,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              bar(180, 14),
                              const SizedBox(height: 10),
                              bar(80, 10),
                              const SizedBox(height: 10),
                              bar(120, 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    for (var i = 0; i < 3; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [bar(110, 10), bar(56, 10)],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
          const SizedBox(height: 10),
          Text('Mencari produk...', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
        ],
      ),
    );
  }
}
