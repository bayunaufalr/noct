import 'dart:async';

import 'package:flutter/material.dart';

import '../services/noct_mode_service.dart';

/// Switch mode global. Ditempatkan di bagian paling atas halaman Saya.
class NoctModeSelector extends StatelessWidget {
  const NoctModeSelector({super.key, this.compact = false, this.onChanged});

  final bool compact;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: ValueListenableBuilder<NoctAppMode>(
          valueListenable: NoctModeController.mode,
          builder: (context, selectedMode, _) {
            return Container(
              height: compact ? 42 : 52,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                children: [
                  _ModeSegment(
                    label: 'Belajar',
                    selected: selectedMode == NoctAppMode.learning,
                    compact: compact,
                    onTap: () => _select(NoctAppMode.learning),
                  ),
                  const SizedBox(width: 4),
                  _ModeSegment(
                    label: 'Olahraga',
                    selected: selectedMode == NoctAppMode.sport,
                    compact: compact,
                    onTap: () => _select(NoctAppMode.sport),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _select(NoctAppMode mode) {
    unawaited(NoctModeController.setMode(mode));
    onChanged?.call();
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: 'Mode $label',
        child: Material(
          color: selected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: onTap,
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: compact ? 12 : 15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
