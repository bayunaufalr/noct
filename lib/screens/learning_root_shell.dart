import 'package:flutter/material.dart';

import '../widgets/noct_primary_navigation.dart';
import 'admin_communication_panel.dart';
import 'admin_dashboard_page.dart';
import 'dashboard_page.dart';
import 'profile_page.dart';
import 'student_communication_page.dart';
import 'study_plan_page.dart';

/// Shell Belajar memakai bahasa navigasi yang sama dengan VoltStride.
/// Beranda, Rekam, dan Saya selalu terlihat; menu lain dibuka ke atas.
class LearningRootShell extends StatefulWidget {
  const LearningRootShell({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<LearningRootShell> createState() => _LearningRootShellState();
}

class _LearningRootShellState extends State<LearningRootShell> {
  int _page = 0;
  int _communicationTab = 0;

  bool get _isStudent => widget.profile['role'] == 'student';
  void _selectPage(int page) {
    if (!mounted) return;
    setState(() => _page = page);
  }

  void _openCommunications(int tab) {
    setState(() {
      _communicationTab = tab.clamp(0, 2).toInt();
      _page = 3;
    });
  }

  Future<void> _openRecordActions() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Rencana belajar'),
                subtitle: const Text('Atur target dan jadwal belajar pribadi'),
                onTap: () => Navigator.pop(sheetContext, 'plan'),
              ),
              ListTile(
                leading: const Icon(Icons.assignment_outlined),
                title: const Text('Daftar ujian'),
                subtitle: const Text('Buka jadwal dan tes yang tersedia'),
                onTap: () => Navigator.pop(sheetContext, 'exam'),
              ),
              ListTile(
                leading: const Icon(Icons.assignment_turned_in_outlined),
                title: const Text('Penugasan'),
                subtitle: const Text('Lihat tugas dari guru'),
                onTap: () => Navigator.pop(sheetContext, 'task'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    switch (result) {
      case 'plan':
        _selectPage(1);
        break;
      case 'exam':
        _selectPage(0);
        break;
      case 'task':
        _openCommunications(0);
        break;
    }
  }

  Widget _homePage() {
    if (_isStudent) {
      return DashboardPage(
        profile: widget.profile,
        embedded: true,
        onOpenCommunications: _openCommunications,
        onOpenProfile: () => _selectPage(2),
      );
    }
    return AdminDashboardPage(profile: widget.profile, embedded: true);
  }

  Widget _communicationsPage() {
    if (_isStudent) {
      return StudentCommunicationPage(
        key: ValueKey<String>('student-communication-$_communicationTab'),
        profile: widget.profile,
        initialTabIndex: _communicationTab,
      );
    }
    return Scaffold(
      key: ValueKey<String>('admin-communication-$_communicationTab'),
      appBar: AppBar(title: const Text('Informasi & Komunikasi')),
      body: AdminCommunicationPanel(
        key: ValueKey<String>('admin-communication-tabs-$_communicationTab'),
        profile: widget.profile,
        initialTabIndex: _communicationTab,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isHome = _page == 0;
    final pages = <Widget>[
      _homePage(),
      StudyPlanPage(profile: widget.profile),
      ProfilePage(profile: widget.profile),
      _communicationsPage(),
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
                  tooltip: 'Notifikasi',
                  onPressed: () => _openCommunications(1),
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
                IconButton(
                  tooltip: 'Ruang diskusi',
                  onPressed: () => _openCommunications(2),
                  icon: const Icon(Icons.forum_outlined),
                ),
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
        selectedIndex: _page == 3 ? -1 : (_page == 1 ? 1 : (_page == 2 ? 2 : 0)),
        onHome: () => _selectPage(0),
        onRecord: _openRecordActions,
        onMe: () => _selectPage(2),
        actions: [
          NoctNavigationAction(
            label: 'Ujian',
            icon: Icons.assignment_outlined,
            onPressed: () => _selectPage(0),
          ),
          NoctNavigationAction(
            label: 'Rencana belajar',
            icon: Icons.menu_book_outlined,
            onPressed: () => _selectPage(1),
          ),
          NoctNavigationAction(
            label: 'Penugasan',
            icon: Icons.assignment_turned_in_outlined,
            onPressed: () => _openCommunications(0),
          ),
          NoctNavigationAction(
            label: 'Notifikasi',
            icon: Icons.notifications_outlined,
            onPressed: () => _openCommunications(1),
          ),
          NoctNavigationAction(
            label: 'Ruang diskusi',
            icon: Icons.forum_outlined,
            onPressed: () => _openCommunications(2),
          ),
        ],
      ),
    );
  }
}
