import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/sodium_format.dart';

/// Judul bagian dengan keterangan kecil di bawahnya dan aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(container: true, header: true, child: Text(title, style: textTheme.titleMedium)),
                if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: textTheme.bodySmall)],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Label grup huruf kapital kecil di atas kartu pengaturan ("NOTIFIKASI & KEAMANAN").
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: AppColors.muted, fontWeight: FontWeight.w600, letterSpacing: 0.6),
        ),
      ),
    );
  }
}

/// Kartu putih berisi beberapa baris yang dipisah garis tipis selebar kartu.
class GroupedCard extends StatelessWidget {
  const GroupedCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const Divider(), children[i]],
        ],
      ),
    );
  }
}

/// Ikon dalam kotak bulat navy lembut, dipakai sebagai `leading` pada baris pengaturan.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.navy800,
    this.background = AppColors.navy50,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Icon(icon, size: size * 0.48, color: color),
    );
  }
}

/// Tombol kembali bulat putih bergaris tipis, seperti header subhalaman di desain.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    // Center agar tombol tidak ikut melar mengikuti tinggi toolbar.
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Center(
        child: BackButton(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.navy900,
            fixedSize: const Size(42, 42),
            side: const BorderSide(color: AppColors.line),
          ),
        ),
      ),
    );
  }
}

/// AppBar subhalaman: tombol kembali bulat, judul rata kiri, latar kanvas.
AppBar subpageAppBar(String title, {List<Widget>? actions, Key? titleKey}) {
  return AppBar(
    leadingWidth: 64,
    toolbarHeight: 64,
    leading: const AppBackButton(),
    title: Text(title, key: titleKey),
    actions: [...?actions, const SizedBox(width: 12)],
  );
}

/// Ikon makanan berdasarkan nama, agar daftar konsumsi lebih mudah dipindai mata.
IconData foodIconFor(String name) {
  final n = name.toLowerCase();
  bool has(List<String> words) => words.any(n.contains);
  if (has(['mie', 'mi ', 'indomie', 'ramen', 'bakso', 'soto', 'sup'])) return Icons.ramen_dining_outlined;
  if (has(['keripik', 'biskuit', 'chips', 'chitato', 'kue', 'cookie', 'snack'])) return Icons.cookie_outlined;
  if (has(['sosis', 'kornet', 'nugget', 'ayam', 'daging', 'sapi', 'sate'])) return Icons.kebab_dining_outlined;
  if (has(['roti', 'keju', 'sandwich', 'burger'])) return Icons.bakery_dining_outlined;
  if (has(['teh', 'kopi', 'susu', 'minum', 'soda', 'jus', 'botol'])) return Icons.local_cafe_outlined;
  if (has(['sarden', 'ikan', 'tuna', 'udang'])) return Icons.set_meal_outlined;
  if (has(['nasi', 'oat', 'sereal', 'gandum', 'bubur'])) return Icons.rice_bowl_outlined;
  return Icons.restaurant_outlined;
}

class FoodAvatar extends StatelessWidget {
  const FoodAvatar({super.key, required this.name, this.size = 44});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Icon(foodIconFor(name), size: size * 0.46, color: AppColors.navy700),
      ),
    );
  }
}

/// Angka natrium tebal dengan satuan "mg" kecil. Teks polosnya tetap "750 mg".
class SodiumAmount extends StatelessWidget {
  const SodiumAmount(this.mg, {super.key, this.fontSize = 15, this.color = AppColors.navy900});

  final double mg;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final value = formatSodiumMg(mg).replaceAll(' mg', '');
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: value,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: color),
          ),
          TextSpan(
            text: ' mg',
            style: TextStyle(fontSize: fontSize * 0.8, fontWeight: FontWeight.w500, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
