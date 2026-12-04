import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/usecases/record_consumption.dart';
import 'consumption_tile.dart';
import 'field_label.dart';
import 'section_card.dart';

/// Kolom "Waktu": bawaannya jam sekarang, bisa diganti ke jam lebih awal hari ini
/// untuk makanan yang lupa dicatat (mis. sarapan tadi pagi).
///
/// [onChanged] menerima `null` jika memakai jam sekarang.
class ConsumedTimeField extends StatefulWidget {
  const ConsumedTimeField({super.key, required this.now, required this.onChanged, this.enabled = true});

  /// Mengembalikan waktu sekarang (dari notifier agar bisa dipalsukan di test).
  final DateTime Function() now;
  final ValueChanged<DateTime?> onChanged;
  final bool enabled;

  @override
  State<ConsumedTimeField> createState() => _ConsumedTimeFieldState();
}

class _ConsumedTimeFieldState extends State<ConsumedTimeField> {
  DateTime? _value;
  String? _error;

  Future<void> _pick() async {
    final now = widget.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_value ?? now),
      helpText: 'Jam makan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked == null || !mounted) return;
    final value = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    if (value.isAfter(now)) {
      setState(() => _error = consumedAtInFutureMessage);
      return;
    }
    setState(() {
      _value = value;
      _error = null;
    });
    widget.onChanged(value);
  }

  void _reset() {
    setState(() {
      _value = null;
      _error = null;
    });
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final value = _value;
    final label = value == null ? 'Sekarang · ${formatClock(widget.now())}' : 'Hari ini · ${formatClock(value)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Waktu'),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: _error == null ? AppColors.line : const Color(0xFFE04646)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('consumedTimeField'),
            onTap: widget.enabled ? _pick : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 4),
                child: Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 19, color: AppColors.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: 'Waktu konsumsi: $label. Ketuk untuk mengubah jam.',
                        excludeSemantics: true,
                        child: Text(label, style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                      ),
                    ),
                    if (value != null)
                      TextButton(
                        key: const Key('consumedTimeReset'),
                        onPressed: widget.enabled ? _reset : null,
                        child: const Text('Sekarang'),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.only(right: 12),
                        child: Icon(Icons.edit_outlined, size: 18, color: AppColors.muted),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 6),
          child: Semantics(
            liveRegion: _error != null,
            child: Text(
              _error ?? 'Ubah jam jika makanan ini dimakan lebih awal hari ini.',
              style: textTheme.bodySmall?.copyWith(color: _error == null ? AppColors.muted : AppColors.danger),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tombol pilihan cepat (porsi, berat, atau jumlah natrium) yang disusun satu baris dengan lebar sama.
/// Terisi navy saat terpilih; label mengecil jika teks diperbesar agar semua pilihan tetap muat.
class PresetPill extends StatelessWidget {
  const PresetPill({super.key, required this.label, required this.selected, required this.onTap, this.semanticLabel});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Label untuk pembaca layar jika [label] disingkat (mis. "150" → "150 mg").
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Material(
        color: selected ? AppColors.navy900 : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: selected ? AppColors.navy900 : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(fontSize: 13, color: selected ? Colors.white : AppColors.navy900),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Satu baris [PresetPill] dengan lebar sama.
class PresetRow extends StatelessWidget {
  const PresetRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: children[i]),
        ],
      ],
    );
  }
}

/// Pilihan "Simpan ke Catat Cepat" pada form pencatatan.
class SaveToQuickToggle extends StatelessWidget {
  const SaveToQuickToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        key: const Key('saveToQuickSwitch'),
        contentPadding: const EdgeInsets.only(left: 16, right: 12, top: 4, bottom: 4),
        secondary: const IconBadge(icon: Icons.bolt_rounded),
        title: const Text('Simpan ke Catat Cepat'),
        subtitle: const Text('Catat ulang dengan sekali ketuk dari Beranda'),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
