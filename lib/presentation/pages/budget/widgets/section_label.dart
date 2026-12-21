// Widget label bagian pada form anggaran.

import 'package:flutter/material.dart';

// ============================================================
// SectionLabel
// ============================================================

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
    );
  }
}
