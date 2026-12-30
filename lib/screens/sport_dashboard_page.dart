import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/backend_service.dart';
import '../services/noct_account_service.dart';
import '../widgets/noct_mode_selector.dart';
import 'student_login_page.dart';

class SportDashboardPage extends StatefulWidget {
  const SportDashboardPage({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<SportDashboardPage> createState() => _SportDashboardPageState();
}

class _SportDashboardPageState extends State<SportDashboardPage> {
  int _selectedIndex = 0;

  String get _uid => widget.profile['user_id']?.toString() ?? '';

  CollectionReference<Map<String, dynamic>> get _plans => BackendService.db
      .collection('users')
      .doc(_uid)
      .collection('workoutPlans');

  CollectionReference<Map<String, dynamic>> get _sessions => BackendService.db
      .collection('users')
      .doc(_uid)
      .collection('workoutSessions');

  Future<void> _createPlan() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _CreateWorkoutPlanDialog(),
    );
    if (result == null) return;
    try {
      await _plans.add({
        ...result,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': _uid,
        'status': 'active',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Program latihan berhasil disimpan.')),
        );
      }
    } catch (error) {
      _showError('Program gagal disimpan: $error');
    }
  }

  Future<void> _openPlan(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final plan = document.data();
    final exercises = List<String>.from(plan['exercises'] ?? const <String>[]);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plan['name']?.toString() ?? 'Program latihan',
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '${plan['goal'] ?? 'Tujuan belum ditentukan'} • ${(plan['targetMuscles'] as List? ?? const []).join(', ')}',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 12),
              if ((plan['equipment']?.toString() ?? '').isNotEmpty)
                Text('Alat: ${plan['equipment']}'),
              const SizedBox(height: 12),
              const Text('Rangkaian gerakan', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (exercises.isEmpty)
                const Text('Belum ada gerakan dalam program ini.'),
              ...exercises.asMap().entries.map(
                (entry) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 13,
                    backgroundColor: warnaOlahraga.withValues(alpha: 0.1),
                    child: Text('${entry.key + 1}', style: const TextStyle(color: warnaOlahraga, fontSize: 11)),
                  ),
                  title: Text(entry.value),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: warnaOlahraga),
                  onPressed: exercises.isEmpty
                      ? null
                      : () {
                          Navigator.pop(sheetContext);
                          unawaited(_startWorkout(document.id, plan, exercises));
                        },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Mulai latihan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startWorkout(
    String planId,
    Map<String, dynamic> plan,
    List<String> exercises,
  ) async {
    try {
      final session = await _sessions.add({
        'planId': planId,
        'planName': plan['name']?.toString() ?? 'Latihan',
        'exercises': exercises,
        'completedIndexes': <int>[],
        'status': 'in_progress',
        'startedAt': FieldValue.serverTimestamp(),
        'startedAtLocal': DateTime.now().toIso8601String(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WorkoutSessionPage(
            sessionReference: session,
            planName: plan['name']?.toString() ?? 'Latihan',
            exercises: exercises,
          ),
        ),
      );
    } catch (error) {
      _showError('Sesi latihan tidak dapat dimulai: $error');
    }
  }

  Future<void> _openAccountChooser() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const StudentLoginPage(showAccountChooser: true),
      ),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Sesi akun ini akan diakhiri. Akun lain yang sudah ditambahkan tetap tersimpan di perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('BATAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('KELUAR'),
          ),
        ],
      ),
    );
    if (confirmed == true) await BackendService.signOut();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _SportOverview(
        profile: widget.profile,
        plans: _plans,
        sessions: _sessions,
        onCreatePlan: _createPlan,
        onOpenPlans: () => setState(() => _selectedIndex = 1),
      ),
      _WorkoutPlansTab(
        plans: _plans,
        onCreatePlan: _createPlan,
        onOpenPlan: _openPlan,
      ),
      _SportProfileTab(
        profile: widget.profile,
        onManageAccounts: _openAccountChooser,
        onLogout: _logout,
      ),
    ];

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: warnaOlahraga,
          primary: warnaOlahraga,
          surface: const Color(0xFFFFFCFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F3F4),
      ),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Row(
            children: [
              Icon(Icons.bolt_rounded, color: warnaOlahraga),
              SizedBox(width: 8),
              Text('NOCT', style: TextStyle(fontWeight: FontWeight.w900)),
              SizedBox(width: 8),
              Text('OLAHRAGA', style: TextStyle(fontSize: 11, color: warnaOlahraga, letterSpacing: 1.2)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Kelola akun',
              onPressed: _openAccountChooser,
              icon: const Icon(Icons.switch_account_outlined),
            ),
            const SizedBox(width: 6),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: Color(0xFFEDE3E5)),
          ),
        ),
        body: IndexedStack(index: _selectedIndex, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) => setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
            NavigationDestination(icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center), label: 'Program'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Saya'),
          ],
        ),
      ),
    );
  }
}

class _SportOverview extends StatelessWidget {
  const _SportOverview({
    required this.profile,
    required this.plans,
    required this.sessions,
    required this.onCreatePlan,
    required this.onOpenPlans,
  });

  final Map<String, dynamic> profile;
  final CollectionReference<Map<String, dynamic>> plans;
  final CollectionReference<Map<String, dynamic>> sessions;
  final VoidCallback onCreatePlan;
  final VoidCallback onOpenPlans;

  @override
  Widget build(BuildContext context) {
    final name = profile['full_name']?.toString().trim();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [warnaOlahraga, warnaOlahragaGelap],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('MODE OLAHRAGA AKTIF', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(
                'Selamat datang,\n${name?.isNotEmpty == true ? name : 'Atlet NOCT'}',
                style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text('Susun latihan, jalankan program, dan catat progres Anda.', style: TextStyle(color: Colors.white70, height: 1.45)),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: warnaOlahragaGelap),
                onPressed: onCreatePlan,
                icon: const Icon(Icons.add),
                label: const Text('Buat program latihan'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _CountCard(title: 'Program', stream: plans.snapshots(), icon: Icons.calendar_month_outlined)),
            const SizedBox(width: 10),
            Expanded(child: _CountCard(title: 'Sesi latihan', stream: sessions.snapshots(), icon: Icons.timer_outlined)),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Mulai dari sini', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _SportActionCard(
          icon: Icons.view_list_rounded,
          title: 'Program latihan pribadi',
          subtitle: 'Atur tujuan, kelompok otot, alat, dan daftar gerakan.',
          onTap: onOpenPlans,
        ),
        const SizedBox(height: 9),
        _SportActionCard(
          icon: Icons.play_circle_outline_rounded,
          title: 'Mulai sesi latihan',
          subtitle: 'Buka salah satu program untuk menjalankan timer dan checklist.',
          onTap: onOpenPlans,
        ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.title, required this.stream, required this.icon});
  final String title;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Color(0xFFECE3E5))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snapshot) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: warnaOlahraga),
              const SizedBox(height: 8),
              Text(snapshot.hasData ? '${snapshot.data!.docs.length}' : '—', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
              Text(title, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SportActionCard extends StatelessWidget {
  const _SportActionCard({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFECE3E5))),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(backgroundColor: warnaOlahraga.withValues(alpha: 0.1), child: Icon(icon, color: warnaOlahraga)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, height: 1.4)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _WorkoutPlansTab extends StatelessWidget {
  const _WorkoutPlansTab({required this.plans, required this.onCreatePlan, required this.onOpenPlan});
  final CollectionReference<Map<String, dynamic>> plans;
  final VoidCallback onCreatePlan;
  final Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>) onOpenPlan;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: plans.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Program tidak dapat dimuat: ${snapshot.error}')));
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Expanded(child: Text('Program latihan', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900))),
                    FilledButton.icon(onPressed: onCreatePlan, icon: const Icon(Icons.add, size: 18), label: const Text('Buat')),
                  ],
                ),
              ),
            ),
            if (docs.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fitness_center_outlined, size: 48, color: warnaOlahraga),
                        SizedBox(height: 12),
                        Text('Belum ada program latihan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                        SizedBox(height: 6),
                        Text('Buat program pertama dan atur tujuan, otot yang dilatih, alat, serta gerakannya.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.45)),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                sliver: SliverList.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final document = docs[index];
                    final data = document.data();
                    final muscles = List<String>.from(data['targetMuscles'] ?? const <String>[]);
                    final exerciseCount = (data['exercises'] as List? ?? const []).length;
                    return Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Color(0xFFECE3E5))),
                      child: ListTile(
                        onTap: () => onOpenPlan(document),
                        leading: const CircleAvatar(backgroundColor: Color(0xFFF4E8EB), child: Icon(Icons.fitness_center, color: warnaOlahraga)),
                        title: Text(data['name']?.toString() ?? 'Program latihan', style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('${data['goal'] ?? 'Tujuan belum diatur'} • ${muscles.join(', ')}\n$exerciseCount gerakan', style: const TextStyle(fontSize: 11, height: 1.45)),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CreateWorkoutPlanDialog extends StatefulWidget {
  const _CreateWorkoutPlanDialog();

  @override
  State<_CreateWorkoutPlanDialog> createState() => _CreateWorkoutPlanDialogState();
}

class _CreateWorkoutPlanDialogState extends State<_CreateWorkoutPlanDialog> {
  final _nameController = TextEditingController();
  final _equipmentController = TextEditingController();
  final _exerciseController = TextEditingController(text: 'Push-up\nSquat\nPlank');
  final _muscleOptions = const ['Dada', 'Punggung', 'Bahu', 'Bisep', 'Trisep', 'Core', 'Kaki'];
  final Set<String> _selectedMuscles = {'Dada', 'Trisep'};
  String _goal = 'Mengembangkan massa otot';

  @override
  void dispose() {
    _nameController.dispose();
    _equipmentController.dispose();
    _exerciseController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final exercises = _exerciseController.text
        .split(RegExp(r'\r?\n'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (name.isEmpty || _selectedMuscles.isEmpty || exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama program, minimal satu kelompok otot, dan minimal satu gerakan.')),
      );
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'name': name,
      'goal': _goal,
      'targetMuscles': _selectedMuscles.toList(),
      'equipment': _equipmentController.text.trim(),
      'exercises': exercises,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buat program latihan'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Nama program', hintText: 'Contoh: Upper Body A')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _goal,
                decoration: const InputDecoration(labelText: 'Tujuan latihan'),
                items: const [
                  DropdownMenuItem(value: 'Mengembangkan massa otot', child: Text('Mengembangkan massa otot')),
                  DropdownMenuItem(value: 'Meningkatkan kekuatan', child: Text('Meningkatkan kekuatan')),
                  DropdownMenuItem(value: 'Daya tahan dan kebugaran', child: Text('Daya tahan dan kebugaran')),
                  DropdownMenuItem(value: 'Meningkatkan kemampuan lari', child: Text('Meningkatkan kemampuan lari')),
                  DropdownMenuItem(value: 'Kebugaran umum', child: Text('Kebugaran umum')),
                ],
                onChanged: (value) => setState(() => _goal = value ?? _goal),
              ),
              const SizedBox(height: 14),
              const Text('Kelompok otot (bisa lebih dari satu)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _muscleOptions.map((muscle) => FilterChip(
                  label: Text(muscle),
                  selected: _selectedMuscles.contains(muscle),
                  selectedColor: const Color(0xFFF0DDE2),
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      _selectedMuscles.add(muscle);
                    } else {
                      _selectedMuscles.remove(muscle);
                    }
                  }),
                )).toList(),
              ),
              const SizedBox(height: 12),
              TextField(controller: _equipmentController, decoration: const InputDecoration(labelText: 'Alat yang digunakan', hintText: 'Contoh: dumbbell, barbel, bench. Kosongkan jika tanpa alat.')),
              const SizedBox(height: 12),
              TextField(
                controller: _exerciseController,
                minLines: 3,
                maxLines: 7,
                decoration: const InputDecoration(
                  labelText: 'Daftar gerakan',
                  helperText: 'Satu gerakan per baris. Contoh: Bench Dips, Push-up, Dumbbell Row.',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: warnaOlahraga), onPressed: _save, child: const Text('SIMPAN PROGRAM')),
      ],
    );
  }
}

class WorkoutSessionPage extends StatefulWidget {
  const WorkoutSessionPage({super.key, required this.sessionReference, required this.planName, required this.exercises});

  final DocumentReference<Map<String, dynamic>> sessionReference;
  final String planName;
  final List<String> exercises;

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage> {
  final Stopwatch _stopwatch = Stopwatch()..start();
  Timer? _ticker;
  final Set<int> _completed = {};
  bool _finishing = false;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds = _stopwatch.elapsed.inSeconds);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  String get _time {
    final hours = _seconds ~/ 3600;
    final minutes = (_seconds % 3600) ~/ 60;
    final seconds = _seconds % 60;
    return hours > 0
        ? '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _toggleExercise(int index, bool completed) async {
    setState(() {
      if (completed) {
        _completed.add(index);
      } else {
        _completed.remove(index);
      }
    });
    try {
      await widget.sessionReference.update({
        'completedIndexes': _completed.toList()..sort(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checklist belum tersinkron. Periksa koneksi internet.')),
        );
      }
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    _stopwatch.stop();
    _ticker?.cancel();
    try {
      await widget.sessionReference.update({
        'status': 'completed',
        'completedIndexes': _completed.toList()..sort(),
        'durationSeconds': _seconds,
        'endedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      _stopwatch.start();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds = _stopwatch.elapsed.inSeconds);
      });
      if (mounted) {
        setState(() => _finishing = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sesi belum dapat disimpan: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.planName), backgroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: warnaOlahraga, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                const Text('WAKTU LATIHAN', style: TextStyle(color: Colors.white70, letterSpacing: 1.2, fontSize: 11)),
                const SizedBox(height: 8),
                Text(_time, style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text('${_completed.length} dari ${widget.exercises.length} gerakan selesai', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('Checklist gerakan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...widget.exercises.asMap().entries.map((entry) => Card(
            elevation: 0,
            color: Colors.white,
            child: CheckboxListTile(
              value: _completed.contains(entry.key),
              activeColor: warnaOlahraga,
              title: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('Gerakan ${entry.key + 1}'),
              onChanged: _finishing ? null : (value) => _toggleExercise(entry.key, value == true),
            ),
          )),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: warnaOlahraga, minimumSize: const Size.fromHeight(50)),
            onPressed: _finishing ? null : _finish,
            icon: const Icon(Icons.flag_outlined),
            label: Text(_finishing ? 'Menyimpan...' : 'Selesaikan sesi latihan'),
          ),
        ],
      ),
    );
  }
}

class _SportProfileTab extends StatelessWidget {
  const _SportProfileTab({required this.profile, required this.onManageAccounts, required this.onLogout});
  final Map<String, dynamic> profile;
  final VoidCallback onManageAccounts;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final accounts = NoctAccountService.savedAccounts;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text('Saya', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          color: Colors.white,
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFF0DDE2), child: Icon(Icons.person, color: warnaOlahraga)),
            title: Text(profile['full_name']?.toString() ?? 'Pengguna NOCT', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(profile['email']?.toString() ?? ''),
          ),
        ),
        const SizedBox(height: 18),
        const Text('Mode aplikasi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        const NoctModeSelector(),
        const SizedBox(height: 8),
        const Text('Pilih Belajar untuk membuka CBT atau Olahraga untuk mengelola latihan.', style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.4)),
        const SizedBox(height: 18),
        Card(
          elevation: 0,
          color: Colors.white,
          child: ListTile(
            leading: const Icon(Icons.switch_account_outlined, color: warnaOlahraga),
            title: const Text('Kelola akun tersimpan', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${accounts.length} akun tersimpan di perangkat'),
            trailing: const Icon(Icons.chevron_right),
            onTap: onManageAccounts,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          color: Colors.white,
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('Keluar dari akun ini', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700)),
            onTap: onLogout,
          ),
        ),
      ],
    );
  }
}
