import 'package:flutter/material.dart';

/// Label tebal di atas kolom isian, seperti form di desain.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 6),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontSize: 13, color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}
