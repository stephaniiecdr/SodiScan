import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/sodium_format.dart';
import '../../../domain/entities/food_consumption.dart';
import '../../../domain/entities/risk_status.dart';
import '../../../domain/validation/consumption_rules.dart';
import '../../providers/add_consumption_notifier.dart';
import '../../providers/manual_entry_draft.dart';
import '../../widgets/consumption_extras.dart';
import '../../widgets/field_label.dart';
import '../../widgets/form_feedback.dart';
import '../../widgets/keyboard_safe.dart';
import '../../widgets/risk_status_badge.dart';

/// Form Input Manual / Edit: kolom isian bisa digulir, pratinjau total dan tombol Simpan
/// menempel di bawah sehingga tetap terlihat di atas keyboard.
class ConsumptionForm extends StatefulWidget {
  const ConsumptionForm({super.key, this.initial, this.draft, this.header, this.padding = const EdgeInsets.all(20)});

  final FoodConsumption? initial;

  /// Isian awal dari pencarian produk yang gagal (nama produk dan barcode).
  final ManualEntryDraft? draft;

  /// Widget di atas form, misalnya kotak info.
  final Widget? header;

  /// Padding horizontal mengikuti lebar layar (lihat `adaptivePadding`).
  final EdgeInsets padding;

  @override
  State<ConsumptionForm> createState() => _ConsumptionFormState();
}

class _ConsumptionFormState extends State<ConsumptionForm> {
  static const List<int> _quickAmounts = [150, 300, 500, 750, 1000];

  final _formKey = GlobalKey<FormState>();
  late final _productNameController = TextEditingController(
    text: widget.initial?.productName ?? widget.draft?.productName,
  );
  late final _sodiumController = TextEditingController(text: widget.initial?.sodiumMg.round().toString());
  final _productNameFocus = FocusNode();
  final _sodiumFocus = FocusNode();

  /// Jam konsumsi yang dipilih; `null` berarti sekarang.
  DateTime? _consumedAt;
  bool _saveToQuick = false;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    _sodiumController.addListener(_onSodiumChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AddConsumptionNotifier>().clearSubmitError();
    });
  }

  @override
  void dispose() {
    _sodiumController.removeListener(_onSodiumChanged);
    _productNameController.dispose();
    _sodiumController.dispose();
    _productNameFocus.dispose();
    _sodiumFocus.dispose();
    super.dispose();
  }

  void _onSodiumChanged() => setState(() {});

  Future<void> _submit() async {
    final notifier = context.read<AddConsumptionNotifier>();
    if (notifier.state.isSubmitting) return;
    if (!_formKey.currentState!.validate()) {
      _focusFirstInvalidField();
      return;
    }

    final saved = await _save(notifier);
    if (!mounted || !saved) return;
    await _onSaved();
  }

  Future<bool> _save(AddConsumptionNotifier notifier) {
    final productName = _productNameController.text;
    final sodiumMg = parseSodiumMg(_sodiumController.text)!.toDouble();
    return _isEditing
        ? notifier.update(widget.initial!, productName: productName, sodiumMg: sodiumMg)
        : notifier.submit(
            productName: productName,
            sodiumMg: sodiumMg,
            barcode: widget.draft?.barcode,
            consumedAt: _consumedAt,
            saveToQuick: _saveToQuick,
          );
  }

  Future<void> _onSaved() async {
    _formKey.currentState!.reset();
    _productNameController.clear();
    _sodiumController.clear();
    FocusScope.of(context).unfocus();
    showSuccessFeedback(
      ScaffoldMessenger.of(context),
      _isEditing ? 'Perubahan berhasil disimpan.' : 'Konsumsi berhasil disimpan.',
    );
    await Navigator.of(context).maybePop(true);
  }

  void _focusFirstInvalidField() {
    final invalid = validateProductName(_productNameController.text) != null ? _productNameFocus : _sodiumFocus;
    invalid.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AddConsumptionNotifier>().state;
    final isSubmitting = state.isSubmitting;
    final textTheme = Theme.of(context).textTheme;
    final entered = parseSodiumMg(_sodiumController.text);

    final horizontal = EdgeInsets.only(left: widget.padding.left, right: widget.padding.right);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: horizontal.copyWith(top: 4, bottom: 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (widget.header != null) ...[widget.header!, const SizedBox(height: 24)],
                Semantics(
                  header: true,
                  child: Text(_isEditing ? 'Ubah Konsumsi' : 'Catat Konsumsi', style: textTheme.titleMedium),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Nama Makanan'),
                TextFormField(
                  key: const Key('productNameField'),
                  controller: _productNameController,
                  focusNode: _productNameFocus,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) => _sodiumFocus.requestFocus(),
                  onTapOutside: dismissKeyboard,
                  scrollPadding: fieldScrollPadding,
                  decoration: const InputDecoration(hintText: 'Contoh: Nasi goreng'),
                  validator: validateProductName,
                ),
                const SizedBox(height: 16),
                const FieldLabel('Jumlah Sodium'),
                TextFormField(
                  key: const Key('sodiumField'),
                  controller: _sodiumController,
                  focusNode: _sodiumFocus,
                  enabled: !isSubmitting,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  onTapOutside: dismissKeyboard,
                  scrollPadding: fieldScrollPadding,
                  decoration: const InputDecoration(
                    hintText: '750',
                    helperText: 'Angka bulat, lihat label Informasi Nilai Gizi',
                    suffixText: 'mg',
                  ),
                  validator: validateSodiumMg,
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: 16),
                  // Satu baris; satuan "mg" di label agar kelima pilihan muat.
                  const FieldLabel('Jumlah cepat (mg)'),
                  PresetRow(
                    children: [
                      for (final amount in _quickAmounts)
                        PresetPill(
                          key: Key('quickAmount_$amount'),
                          label: '$amount',
                          semanticLabel: '$amount mg',
                          selected: entered == amount,
                          onTap: isSubmitting ? null : () => _sodiumController.text = '$amount',
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ConsumedTimeField(
                    now: context.read<AddConsumptionNotifier>().now,
                    enabled: !isSubmitting,
                    onChanged: (value) => _consumedAt = value,
                  ),
                  if (state.quickFoodsEnabled) ...[
                    const SizedBox(height: 16),
                    SaveToQuickToggle(
                      value: _saveToQuick,
                      onChanged: isSubmitting ? null : (value) => setState(() => _saveToQuick = value),
                    ),
                  ],
                ],
              ],
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: horizontal.copyWith(top: 12, bottom: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_isEditing && state.summary != null) ...[
                      _TotalPreview(
                        totalMg: state.summary!.totalSodiumMg + (entered != null && entered > 0 ? entered : 0),
                        limitMg: state.summary!.dailyLimitMg,
                      ),
                      const SizedBox(height: 10),
                    ],
                    // Di footer agar pesan gagal simpan selalu terlihat di dekat tombol Simpan.
                    if (state.submitErrorMessage != null) ...[
                      FormErrorText(state.submitErrorMessage!, key: const Key('submitErrorText')),
                      const SizedBox(height: 10),
                    ],
                    SubmitButton(
                      buttonKey: const Key('submitButton'),
                      label: _isEditing ? 'Simpan Perubahan' : 'Simpan Konsumsi',
                      isSubmitting: isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Total hari ini menjadi … mg" beserta status jika catatan ini disimpan.
class _TotalPreview extends StatelessWidget {
  const _TotalPreview({required this.totalMg, required this.limitMg});

  final double totalMg;
  final double limitMg;

  @override
  Widget build(BuildContext context) {
    final status = RiskStatus.fromTotal(totalMg, limitMg: limitMg);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Total hari ini menjadi '),
                TextSpan(
                  text: formatSodiumMg(totalMg),
                  style: TextStyle(fontWeight: FontWeight.w700, color: riskStatusColor(status)),
                ),
              ],
            ),
            key: const Key('totalPreviewText'),
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted, fontSize: 13),
          ),
          RiskStatusBadge(status: status, small: true),
        ],
      ),
    );
  }
}
