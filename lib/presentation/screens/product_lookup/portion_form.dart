import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/sodium_format.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/entities/risk_status.dart';
import '../../../domain/validation/product_rules.dart';
import '../../providers/add_consumption_notifier.dart';
import '../../providers/manual_entry_draft.dart';
import '../../providers/product_lookup_notifier.dart';
import '../../widgets/consumption_extras.dart';
import '../../widgets/field_label.dart';
import '../../widgets/form_feedback.dart';
import '../../widgets/keyboard_safe.dart';
import '../../widgets/risk_status_badge.dart';

class PortionForm extends StatefulWidget {
  const PortionForm({super.key, required this.product});

  final Product product;

  @override
  State<PortionForm> createState() => _PortionFormState();
}

class _PortionFormState extends State<PortionForm> {
  static const List<double> _servingPresets = [0.5, 1, 1.5, 2];
  static const List<double> _gramPresets = [50, 100, 150, 200];

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _amountFocus = FocusNode();

  /// Jam konsumsi yang dipilih; `null` berarti sekarang.
  DateTime? _consumedAt;
  bool _saveToQuick = false;

  bool get _isServing => widget.product.unit == ConsumptionUnit.serving;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  String _format(double value) {
    final text = value % 1 == 0 ? value.toInt().toString() : value.toString();
    return text.replaceAll('.', ',');
  }

  void _setAmount(double value) {
    _amountController.text = _format(value);
    _amountController.selection = TextSelection.collapsed(offset: _amountController.text.length);
  }

  void _nudge(double delta) {
    final current = parseAmount(_amountController.text) ?? 0;
    final next = (current + delta).clamp(delta.abs(), maxAmountFor(widget.product.unit));
    _setAmount(next.toDouble());
  }

  Future<void> _submit() async {
    final notifier = context.read<ProductLookupNotifier>();
    if (notifier.state.isSubmitting) return;
    if (!_formKey.currentState!.validate()) {
      _amountFocus.requestFocus();
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final saved = await notifier.submit(parseAmount(_amountController.text)!, consumedAt: _consumedAt);
    if (!mounted || !saved) return;

    showSuccessFeedback(messenger, 'Konsumsi berhasil disimpan.');
    navigator.pop(LookupResult.saved(saveToQuick: _saveToQuick ? notifier.lastSaved : null));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProductLookupNotifier>().state;
    final home = context.watch<AddConsumptionNotifier?>();
    final today = home?.state.summary;
    final isSubmitting = state.isSubmitting;
    final amount = parseAmount(_amountController.text);
    final preview = amount == null || amount <= 0 || !amount.isFinite ? null : widget.product.sodiumFor(amount);
    final step = _isServing ? 0.5 : 10.0;
    final presets = _isServing ? _servingPresets : _gramPresets;
    final unitLabel = _isServing ? 'porsi' : 'g';
    final textTheme = Theme.of(context).textTheme;
    final stepperStyle = IconButton.styleFrom(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.navy900,
      fixedSize: const Size(52, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      side: const BorderSide(color: AppColors.line),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Catat Konsumsi', style: textTheme.titleMedium)),
          const SizedBox(height: 14),
          // Waktu dan Catat Cepat di atas porsi, agar porsi, perkiraan, dan tombol Simpan tetap berdekatan.
          ConsumedTimeField(
            now: home?.now ?? DateTime.now,
            enabled: !isSubmitting,
            onChanged: (value) => _consumedAt = value,
          ),
          if (home?.state.quickFoodsEnabled ?? false) ...[
            const SizedBox(height: 16),
            SaveToQuickToggle(
              value: _saveToQuick,
              onChanged: isSubmitting ? null : (value) => setState(() => _saveToQuick = value),
            ),
          ],
          const SizedBox(height: 16),
          FieldLabel(_isServing ? 'Jumlah Porsi' : 'Berat Dikonsumsi'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: _isServing ? 'Kurangi porsi' : 'Kurangi berat',
                style: stepperStyle,
                icon: const Icon(Icons.remove_rounded, size: 20),
                onPressed: isSubmitting || amount == null || amount <= step ? null : () => _nudge(-step),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  key: const Key('amountField'),
                  controller: _amountController,
                  focusNode: _amountFocus,
                  enabled: !isSubmitting,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(fontSize: 18, color: AppColors.ink),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  onTapOutside: dismissKeyboard,
                  scrollPadding: fieldScrollPadding,
                  decoration: InputDecoration(suffixText: unitLabel),
                  validator: (value) => validateAmount(value, widget.product.unit),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: _isServing ? 'Tambah porsi' : 'Tambah berat',
                style: stepperStyle,
                icon: const Icon(Icons.add_rounded, size: 20),
                onPressed: isSubmitting ? null : () => _nudge(step),
              ),
            ],
          ),
          // Contoh rata kiri, sejajar dengan tepi kiri tombol −.
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              _isServing ? 'Contoh: 1 atau 0,5' : 'Produk ini hanya punya data per 100 g',
              style: textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 12),
          // Empat pilihan cepat dalam satu baris dengan lebar sama.
          PresetRow(
            children: [
              for (final preset in presets)
                PresetPill(
                  label: '${_format(preset)} $unitLabel',
                  selected: amount == preset,
                  onTap: isSubmitting ? null : () => _setAmount(preset),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _EstimateCard(previewMg: preview, todayTotalMg: today?.totalSodiumMg, limitMg: today?.dailyLimitMg),
          if (state.submitErrorMessage != null) ...[
            const SizedBox(height: 12),
            FormErrorText(state.submitErrorMessage!),
          ],
          const SizedBox(height: 16),
          SubmitButton(
            buttonKey: const Key('saveProductButton'),
            label: 'Simpan Konsumsi',
            isSubmitting: isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// Kartu navy berisi perkiraan natrium, porsi dari target harian, dan total hari ini setelah dicatat.
class _EstimateCard extends StatelessWidget {
  const _EstimateCard({required this.previewMg, required this.todayTotalMg, required this.limitMg});

  final double? previewMg;
  final double? todayTotalMg;
  final double? limitMg;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final preview = previewMg;
    final limit = limitMg;
    final after = todayTotalMg == null ? null : todayTotalMg! + (preview ?? 0);
    final muted = Colors.white.withValues(alpha: 0.72);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.navy900, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Perkiraan natrium: ',
                    style: textTheme.bodyMedium?.copyWith(color: muted, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  TextSpan(
                    text: preview == null ? '-' : formatSodiumMg(preview),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.6),
                  ),
                ],
              ),
              key: const Key('sodiumPreviewText'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
          if (preview != null && limit != null && limit > 0) ...[
            const SizedBox(height: 4),
            Text(
              '${(preview / limit * 100).round()}% dari target harian',
              style: textTheme.bodySmall?.copyWith(color: muted, fontWeight: FontWeight.w600),
            ),
          ],
          if (after != null && limit != null) ...[
            const SizedBox(height: 14),
            Divider(color: Colors.white.withValues(alpha: 0.1)),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Total hari ini → '),
                      TextSpan(
                        text: formatSodiumMg(after),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ],
                  ),
                  style: textTheme.bodyMedium?.copyWith(color: muted, fontSize: 13),
                ),
                RiskStatusBadge(status: RiskStatus.fromTotal(after, limitMg: limit), onDark: true, small: true),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
