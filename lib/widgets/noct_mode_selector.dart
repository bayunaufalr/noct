import 'dart:async';

import 'package:flutter/material.dart';

import '../services/noct_mode_service.dart';

class NoctModeSelector extends StatelessWidget {
  const NoctModeSelector({super.key, this.compact = false, this.onChanged});

  final bool compact;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<NoctAppMode>(
      valueListenable: NoctModeController.mode,
      builder: (context, selectedMode, _) {
        return SegmentedButton<NoctAppMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment<NoctAppMode>(
              value: NoctAppMode.learning,
              icon: const Icon(Icons.school_outlined),
              label: compact ? null : const Text('Belajar'),
              tooltip: 'Mode Belajar',
            ),
            ButtonSegment<NoctAppMode>(
              value: NoctAppMode.sport,
              icon: const Icon(Icons.fitness_center),
              label: compact ? null : const Text('Olahraga'),
              tooltip: 'Mode Olahraga',
            ),
          ],
          selected: {selectedMode},
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) {
              unawaited(NoctModeController.setMode(selection.first));
              onChanged?.call();
            }
          },
        );
      },
    );
  }
}
