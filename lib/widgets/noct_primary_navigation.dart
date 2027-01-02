import 'package:flutter/material.dart';

class NoctNavigationAction {
  const NoctNavigationAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

/// Navigasi utama NOCT: hanya Beranda, Rekam, Saya.
/// Tombol lain berada pada panel yang dapat dibuka ke arah atas.
class NoctPrimaryNavigation extends StatefulWidget {
  const NoctPrimaryNavigation({
    super.key,
    required this.selectedIndex,
    required this.onHome,
    required this.onRecord,
    required this.onMe,
    this.actions = const [],
    this.showRecord = true,
  });

  final int selectedIndex;
  final VoidCallback onHome;
  final VoidCallback onRecord;
  final VoidCallback onMe;
  final List<NoctNavigationAction> actions;
  final bool showRecord;

  @override
  State<NoctPrimaryNavigation> createState() => _NoctPrimaryNavigationState();
}

class _NoctPrimaryNavigationState extends State<NoctPrimaryNavigation> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.actions.isNotEmpty)
                SizedBox(
                  height: 18,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 18),
                    padding: EdgeInsets.zero,
                    tooltip: _expanded ? 'Sembunyikan menu' : 'Tampilkan menu lainnya',
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: AnimatedRotation(
                      turns: _expanded ? .5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.keyboard_arrow_up_rounded,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.bottomCenter,
                child: _expanded
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(12, 5, 12, 10),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 9,
                          runSpacing: 9,
                          children: widget.actions.map((action) {
                            return SizedBox(
                              width: 104,
                              child: Material(
                                color: colors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    setState(() => _expanded = false);
                                    action.onPressed();
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(action.icon, size: 21, color: colors.onSurface),
                                        const SizedBox(height: 5),
                                        Text(
                                          action.label,
                                          maxLines: 2,
                                          textAlign: TextAlign.center,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: colors.onSurface,
                                            fontSize: 10,
                                            height: 1.1,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              SizedBox(
                height: 66,
                child: Row(
                  children: [
                    Expanded(
                      child: _PrimaryNavItem(
                        label: 'Beranda',
                        icon: Icons.home_outlined,
                        selectedIcon: Icons.home_rounded,
                        selected: widget.selectedIndex == 0,
                        onTap: widget.onHome,
                      ),
                    ),
                    if (widget.showRecord)
                      Expanded(
                        child: _PrimaryNavItem(
                          label: 'Rekam',
                          icon: Icons.add_rounded,
                          selectedIcon: Icons.add_rounded,
                          selected: widget.selectedIndex == 1,
                          prominent: true,
                          onTap: widget.onRecord,
                        ),
                      ),
                    Expanded(
                      child: _PrimaryNavItem(
                        label: 'Saya',
                        icon: Icons.person_outline_rounded,
                        selectedIcon: Icons.person_rounded,
                        selected: widget.selectedIndex == 2,
                        onTap: widget.onMe,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryNavItem extends StatelessWidget {
  const _PrimaryNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
    this.prominent = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final bool prominent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = colors.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (prominent)
                Container(
                  width: 54,
                  height: 47,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: Icon(selectedIcon, size: 29, color: colors.onPrimary),
                )
              else
                Icon(
                  selected ? selectedIcon : icon,
                  size: 30,
                  color: selected ? accent : colors.onSurfaceVariant,
                ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  height: 1,
                  fontWeight: selected || prominent ? FontWeight.w800 : FontWeight.w600,
                  color: prominent ? accent : selected ? accent : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
