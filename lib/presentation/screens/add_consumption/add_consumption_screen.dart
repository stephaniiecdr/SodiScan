import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/food_consumption.dart';
import '../../providers/manual_entry_draft.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/section_card.dart';
import 'consumption_form.dart';

class AddConsumptionScreen extends StatelessWidget {
  const AddConsumptionScreen({super.key, this.consumption, this.draft});

  final FoodConsumption? consumption;

  /// Isian awal saat datang dari pencarian produk yang tidak berhasil.
  final ManualEntryDraft? draft;

  static Route<bool> route({FoodConsumption? consumption, ManualEntryDraft? draft}) {
    return MaterialPageRoute<bool>(
      settings: RouteSettings(name: consumption == null ? '/consumption/add' : '/consumption/edit'),
      builder: (_) => AddConsumptionScreen(consumption: consumption, draft: draft),
    );
  }

  @override
  Widget build(BuildContext context) {
    final barcode = draft?.barcode;

    return Scaffold(
      appBar: subpageAppBar(consumption == null ? 'Input Manual' : 'Edit Konsumsi'),
      body: ConsumptionForm(
        initial: consumption,
        draft: draft,
        padding: adaptivePadding(context, base: 20),
        header: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(AppRadius.md)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, color: AppColors.navy800, size: 19),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  consumption != null
                      ? 'Perbaiki nama makanan atau jumlah sodium yang salah input. Waktu konsumsi tidak berubah.'
                      : barcode != null
                      ? 'Data natrium untuk barcode $barcode belum tersedia. '
                            'Isi jumlah sodium sesuai label Informasi Nilai Gizi di kemasan.'
                      : 'Gunakan Input Manual jika produk tidak ditemukan atau Anda sedang offline.',
                  key: const Key('manualEntryIntro'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.navy800, fontSize: 13, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
