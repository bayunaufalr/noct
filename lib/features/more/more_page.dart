import 'package:flutter/material.dart';

import '../../services/app_language_service.dart';

class MorePage extends StatelessWidget {
  const MorePage({
    super.key,
    required this.onOpenTimer,
    required this.onOpenStrength,
  });

  final VoidCallback onOpenTimer;
  final VoidCallback onOpenStrength;

  String _text(BuildContext context, String indonesia, String english) =>
      AppLanguageService.text(context, indonesia, english);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_text(context, 'Lainnya', 'More'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _sectionTitle(context, _text(context, 'ALAT LATIHAN', 'TRAINING TOOLS')),
          _menuItem(
            context,
            icon: Icons.timer_outlined,
            title: _text(context, 'Timer latihan', 'Workout timer'),
            subtitle: _text(context, 'Timer interval dan stopwatch.', 'Interval timer and stopwatch.'),
            onTap: onOpenTimer,
          ),
          _menuItem(
            context,
            icon: Icons.fitness_center_outlined,
            title: _text(context, 'Latihan kekuatan', 'Strength training'),
            subtitle: _text(context, 'Buat program, preset, set, dan repetisi sendiri.', 'Create your own plans, presets, sets and reps.'),
            onTap: onOpenStrength,
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: ListTile(
        dense: true,
        minVerticalPadding: 9,
        leading: Icon(icon, color: colors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        onTap: onTap,
      ),
    );
  }
}
