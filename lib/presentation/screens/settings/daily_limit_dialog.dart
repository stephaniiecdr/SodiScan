import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/sodium_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/validation/settings_rules.dart';

/// Bottom sheet untuk mengubah target natrium harian. Mengembalikan nilai baru, atau
/// `null` jika dibatalkan.
Future<int?> showDailyLimitDialog(BuildContext context, {required int current}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _DailyLimitSheet(current: current),
  );
}

class _DailyLimitSheet extends StatefulWidget {
  const _DailyLimitSheet({required this.current});

  final int current;

  @override
  State<_DailyLimitSheet> createState() => _DailyLimitSheetState();
}

class _DailyLimitSheetState extends State<_DailyLimitSheet> {
  static const List<(int, String)> _presets = [(1500, 'Ideal'), (2000, 'Rekomendasi WHO'), (2300, 'Batas atas')];
  static const int _step = 100;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(text: '${widget.current}');

  int? get _value => int.tryParse(_controller.text.trim());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _set(int value) => setState(() => _controller.text = '$value');

  void _nudge(int delta) {
    final next = ((_value ?? widget.current) + delta).clamp(minDailyLimitMg, maxDailyLimitMg);
    _set(next);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(parseDailyLimit(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final value = _value;
    final stepperStyle = IconButton.styleFrom(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.navy900,
      fixedSize: const Size(56, 56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      side: const BorderSide(color: AppColors.line),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text('Target Natrium Harian', style: textTheme.titleLarge?.copyWith(fontSize: 18)),
                ),
                const SizedBox(height: 4),
                Text(
                  'Batas umum WHO 2000 mg. Untuk hipertensi biasanya disarankan 1500 mg.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      tooltip: 'Kurangi $_step mg',
                      style: stepperStyle,
                      icon: const Icon(Icons.remove_rounded),
                      onPressed: () => _nudge(-_step),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: const Key('dailyLimitField'),
                        controller: _controller,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(fontSize: 22),
                        decoration: const InputDecoration(
                          fillColor: AppColors.canvas,
                          hintText: 'Target',
                          suffixText: 'mg',
                          helperText: 'Antara $minDailyLimitMg dan $maxDailyLimitMg mg',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        ),
                        validator: validateDailyLimit,
                        onChanged: (_) => setState(() {}),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Tambah $_step mg',
                      style: stepperStyle,
                      icon: const Icon(Icons.add_rounded),
                      onPressed: () => _nudge(_step),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (var i = 0; i < _presets.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _PresetTile(
                          key: Key('dailyLimitPreset_${_presets[i].$1}'),
                          value: _presets[i].$1,
                          label: _presets[i].$2,
                          selected: value == _presets[i].$1,
                          onTap: () => _set(_presets[i].$1),
                        ),
                      ),
                    ],
                  ],
                ),
                if (value != null && value > 0) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Status Mendekati Batas dimulai di atas ${(value * nearLimitRatio).round()} mg '
                    '(${(nearLimitRatio * 100).round()}%) dan Bahaya di atas $value mg.',
                    style: textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('saveDailyLimitButton'),
                  onPressed: _submit,
                  child: const Text('Simpan Target'),
                ),
                const SizedBox(height: 6),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({super.key, required this.value, required this.label, required this.selected, required this.onTap});

  final int value;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.navy900 : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: selected ? AppColors.navy900 : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              children: [
                Text(
                  '$value mg',
                  style: textTheme.titleSmall?.copyWith(color: selected ? Colors.white : AppColors.navy900),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    color: selected ? Colors.white.withValues(alpha: 0.8) : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
