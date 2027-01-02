import 'package:flutter/material.dart';

import '../widgets/noct_primary_navigation.dart';
import 'admin_dashboard_page.dart';
import 'dashboard_page.dart';
import 'profile_page.dart';
import 'study_plan_page.dart';

/// Shell Belajar memakai bahasa navigasi yang sama dengan VoltStride.
/// Beranda dan Saya selalu terlihat; menu ujian/rencana dibuka dari panel atas.
class LearningRootShell extends StatefulWidget {
  const LearningRootShell({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<LearningRootShell> createState() => _LearningRootShellState();
}

class _LearningRootShellState extends State<LearningRootShell> {
  int _page = 0;

  bool get _isStudent => widget.profile['role'] == 'student';
  void _selectPage(int page) {
    if (!mounted) return;
    setState(() => _page = page);
  }


  Widget _homePage() {
    if (_isStudent) {
      return DashboardPage(
        profile: widget.profile,
        embedded: true,
        showLegacyCommunications: false,
        onOpenProfile: () => _selectPage(2),
      );
    }
    return AdminDashboardPage(profile: widget.profile, embedded: true);
  }


  @override
  Widget build(BuildContext context) {
    final isHome = _page == 0;
    final pages = <Widget>[
      _homePage(),
      StudyPlanPage(profile: widget.profile),
      ProfilePage(profile: widget.profile),
    ];

    return Scaffold(
      appBar: isHome
          ? AppBar(
              title: const Text(
                'NOCT',
                style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .2),
              ),
              actions: [
                IconButton(
                  tooltip: 'Saya',
                  onPressed: () => _selectPage(2),
                  icon: const Icon(Icons.account_circle_outlined),
                ),
                const SizedBox(width: 4),
              ],
            )
          : null,
      body: IndexedStack(index: _page, children: pages),
      bottomNavigationBar: NoctPrimaryNavigation(
        showRecord: false,
        selectedIndex: _page == 1 ? -1 : (_page == 2 ? 2 : 0),
        onHome: () => _selectPage(0),
        onRecord: () => _selectPage(1),
        onMe: () => _selectPage(2),
        actions: [
          NoctNavigationAction(
            label: 'Rencana belajar',
            icon: Icons.menu_book_outlined,
            onPressed: () => _selectPage(1),
          ),
          NoctNavigationAction(
            label: 'Daftar ujian',
            icon: Icons.assignment_outlined,
            onPressed: () => _selectPage(0),
          ),
        ],
      ),
    );
  }
}
