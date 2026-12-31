import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/backend_service.dart';
import '../services/noct_account_service.dart';
import '../widgets/noct_mode_selector.dart';
import 'student_login_page.dart';

class StrengthTrainingPage extends StatefulWidget {
  const StrengthTrainingPage({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<StrengthTrainingPage> createState() => _StrengthTrainingPageState();
}

class _StrengthTrainingPageState extends State<StrengthTrainingPage> {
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

  Future<void> _editPlan(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CreateWorkoutPlanDialog(initialData: document.data()),
    );
    if (result == null) return;
    try {
      await document.reference.update({
        ...result,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Program latihan diperbarui.')),
        );
      }
    } catch (error) {
      _showError('Program gagal diperbarui: $error');
    }
  }

  Future<void> _deletePlan(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus program latihan?'),
        content: Text('Program "${document.data()['name'] ?? 'Latihan'}" akan dihapus. Riwayat sesi yang sudah selesai tidak ikut dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('BATAL')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('HAPUS')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await document.reference.delete();
    } catch (error) {
      _showError('Program gagal dihapus: $error');
    }
  }

  List<Map<String, dynamic>> _normalizeExercises(dynamic raw) {
    if (raw is! List) return <Map<String, dynamic>>[];
    return raw.map((item) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        return <String, dynamic>{
          'name': map['name']?.toString() ?? 'Gerakan',
          'sets': (map['sets'] as num?)?.toInt() ?? 3,
          'mode': map['mode']?.toString() == 'time' ? 'time' : 'reps',
          'reps': (map['reps'] as num?)?.toInt() ?? 12,
          'durationSeconds': (map['durationSeconds'] as num?)?.toInt() ?? 30,
          'restSeconds': (map['restSeconds'] as num?)?.toInt() ?? 60,
        };
      }
      // Kompatibilitas dengan preset string dari Patch 08/09.
      return <String, dynamic>{
        'name': item.toString(),
        'sets': 3,
        'mode': 'reps',
        'reps': 12,
        'durationSeconds': 30,
        'restSeconds': 60,
      };
    }).toList(growable: false);
  }

  int _estimateMinutes(List<Map<String, dynamic>> exercises) {
    var totalSeconds = 0;
    for (final exercise in exercises) {
      final sets = (exercise['sets'] as num?)?.toInt() ?? 3;
      final rest = (exercise['restSeconds'] as num?)?.toInt() ?? 60;
      final workPerSet = exercise['mode'] == 'time'
          ? (exercise['durationSeconds'] as num?)?.toInt() ?? 30
          : ((exercise['reps'] as num?)?.toInt() ?? 12) * 3;
      totalSeconds += sets * workPerSet + (sets - 1).clamp(0, 30).toInt() * rest + 30;
    }
    return (totalSeconds / 60).ceil().clamp(1, 999).toInt();
  }

  Future<void> _openPlan(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final plan = document.data();
    final exercises = _normalizeExercises(plan['exercises']);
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
              ...exercises.asMap().entries.map((entry) {
                final exercise = entry.value;
                final sets = exercise['sets'] as int;
                final detail = exercise['mode'] == 'time'
                    ? '$sets set × ${exercise['durationSeconds']} detik'
                    : '$sets set × ${exercise['reps']} repetisi';
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 13,
                    backgroundColor: warnaOlahraga.withValues(alpha: 0.1),
                    child: Text('${entry.key + 1}', style: const TextStyle(color: warnaOlahraga, fontSize: 11)),
                  ),
                  title: Text(exercise['name'].toString()),
                  subtitle: Text('$detail • Istirahat ${exercise['restSeconds']} detik'),
                );
              }),
              const SizedBox(height: 6),
              Text('Perkiraan durasi: ${_estimateMinutes(exercises)} menit', style: const TextStyle(fontWeight: FontWeight.w700, color: warnaOlahraga)),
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
    List<Map<String, dynamic>> exercises,
  ) async {
    try {
      final session = await _sessions.add({
        'planId': planId,
        'planName': plan['name']?.toString() ?? 'Latihan',
        'exercises': exercises,
        'completedIndexes': <int>[],
        'estimatedDurationMinutes': _estimateMinutes(exercises),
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
        onEditPlan: _editPlan,
        onDeletePlan: _deletePlan,
      ),
      _SportProfileTab(
        profile: widget.profile,
        onManageAccounts: _openAccountChooser,
        onLogout: _logout,
      ),
    ];

    return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          title: const Row(
            children: [
              Icon(Icons.bolt_rounded, color: warnaOlahraga),
              SizedBox(width: 8),
              Text('NOCT', style: TextStyle(fontWeight: FontWeight.w900)),
              SizedBox(width: 8),
              Text('LATIHAN', style: TextStyle(fontSize: 11, color: warnaOlahraga, letterSpacing: 1.2)),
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
        bottomNavigationBar: _StrengthCompactNavigationBar(
          selectedIndex: _selectedIndex,
          onChanged: (index) => setState(() => _selectedIndex = index),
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
          subtitle: 'Atur tujuan, otot, alat, gerakan, set, repetisi, waktu istirahat, dan jadwal.',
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
  const _WorkoutPlansTab({
    required this.plans,
    required this.onCreatePlan,
    required this.onOpenPlan,
    required this.onEditPlan,
    required this.onDeletePlan,
  });

  final CollectionReference<Map<String, dynamic>> plans;
  final VoidCallback onCreatePlan;
  final Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>) onOpenPlan;
  final Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>) onEditPlan;
  final Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>) onDeletePlan;

  int _estimateMinutes(List<dynamic> raw) {
    var seconds = 0;
    for (final item in raw) {
      final exercise = item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{};
      final sets = (exercise['sets'] as num?)?.toInt() ?? 3;
      final rest = (exercise['restSeconds'] as num?)?.toInt() ?? 60;
      final work = exercise['mode'] == 'time'
          ? (exercise['durationSeconds'] as num?)?.toInt() ?? 30
          : ((exercise['reps'] as num?)?.toInt() ?? 12) * 3;
      seconds += sets * work + (sets - 1).clamp(0, 30).toInt() * rest + 30;
    }
    return (seconds / 60).ceil().clamp(1, 999).toInt();
  }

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
                        Text('Buat program sendiri: pilih tujuan, beberapa kelompok otot, alat, gerakan, set, repetisi, dan jadwal mingguan.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.45)),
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
                    final exercises = data['exercises'] as List? ?? const [];
                    final days = List<String>.from(data['scheduledDays'] ?? const <String>[]);
                    final duration = (data['estimatedDurationMinutes'] as num?)?.toInt() ?? _estimateMinutes(exercises);
                    return Card(
                      elevation: 0,
                      color: Theme.of(context).colorScheme.surface,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
                      child: ListTile(
                        onTap: () => onOpenPlan(document),
                        leading: CircleAvatar(backgroundColor: const Color(0xFFF4E8EB), child: Icon(Icons.fitness_center, color: warnaOlahraga)),
                        title: Text(data['name']?.toString() ?? 'Program latihan', style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('${data['goal'] ?? 'Tujuan belum diatur'} • ${muscles.join(', ')}\n${exercises.length} gerakan • ±$duration menit${days.isEmpty ? '' : '\nJadwal: ${days.join(', ')}'}', style: const TextStyle(fontSize: 11, height: 1.45)),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Kelola program',
                          onSelected: (value) {
                            if (value == 'edit') onEditPlan(document);
                            if (value == 'delete') onDeletePlan(document);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Ubah program')),
                            PopupMenuItem(value: 'delete', child: Text('Hapus program')),
                          ],
                        ),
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

class _ExerciseDraft {
  _ExerciseDraft({
    String name = '',
    int sets = 3,
    int reps = 12,
    int durationSeconds = 30,
    int restSeconds = 60,
    this.mode = 'reps',
  })  : name = TextEditingController(text: name),
        sets = TextEditingController(text: '$sets'),
        reps = TextEditingController(text: '$reps'),
        durationSeconds = TextEditingController(text: '$durationSeconds'),
        restSeconds = TextEditingController(text: '$restSeconds');

  final TextEditingController name;
  final TextEditingController sets;
  final TextEditingController reps;
  final TextEditingController durationSeconds;
  final TextEditingController restSeconds;
  String mode;

  void dispose() {
    name.dispose();
    sets.dispose();
    reps.dispose();
    durationSeconds.dispose();
    restSeconds.dispose();
  }
}

class _CreateWorkoutPlanDialog extends StatefulWidget {
  const _CreateWorkoutPlanDialog({this.initialData});
  final Map<String, dynamic>? initialData;

  @override
  State<_CreateWorkoutPlanDialog> createState() => _CreateWorkoutPlanDialogState();
}

class _CreateWorkoutPlanDialogState extends State<_CreateWorkoutPlanDialog> {
  final _nameController = TextEditingController();
  final _equipmentController = TextEditingController();
  final _muscleOptions = const ['Dada', 'Punggung', 'Bahu', 'Bisep', 'Trisep', 'Core', 'Kaki'];
  final _weekdays = const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  final Set<String> _selectedMuscles = {};
  final Set<String> _selectedDays = {};
  final List<_ExerciseDraft> _exercises = [];
  String _goal = 'Mengembangkan massa otot';
  bool _useEquipment = false;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    if (data == null) {
      _exercises.add(_ExerciseDraft(name: 'Bench Dips'));
      _selectedMuscles.addAll(['Dada', 'Trisep']);
      return;
    }
    _nameController.text = data['name']?.toString() ?? '';
    _equipmentController.text = data['equipment']?.toString() ?? '';
    _useEquipment = data['useEquipment'] == true || _equipmentController.text.isNotEmpty;
    _goal = data['goal']?.toString() ?? _goal;
    _selectedMuscles.addAll(List<String>.from(data['targetMuscles'] ?? const <String>[]));
    _selectedDays.addAll(List<String>.from(data['scheduledDays'] ?? const <String>[]));
    final rawExercises = data['exercises'] as List? ?? const [];
    for (final raw in rawExercises) {
      if (raw is Map) {
        final exercise = Map<String, dynamic>.from(raw);
        _exercises.add(_ExerciseDraft(
          name: exercise['name']?.toString() ?? '',
          sets: (exercise['sets'] as num?)?.toInt() ?? 3,
          mode: exercise['mode']?.toString() == 'time' ? 'time' : 'reps',
          reps: (exercise['reps'] as num?)?.toInt() ?? 12,
          durationSeconds: (exercise['durationSeconds'] as num?)?.toInt() ?? 30,
          restSeconds: (exercise['restSeconds'] as num?)?.toInt() ?? 60,
        ));
      } else {
        _exercises.add(_ExerciseDraft(name: raw.toString()));
      }
    }
    if (_exercises.isEmpty) _exercises.add(_ExerciseDraft(name: ''));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _equipmentController.dispose();
    for (final exercise in _exercises) {
      exercise.dispose();
    }
    super.dispose();
  }

  int _durationMinutes() {
    var seconds = 0;
    for (final exercise in _exercises) {
      final sets = int.tryParse(exercise.sets.text) ?? 3;
      final rest = int.tryParse(exercise.restSeconds.text) ?? 60;
      final work = exercise.mode == 'time'
          ? int.tryParse(exercise.durationSeconds.text) ?? 30
          : (int.tryParse(exercise.reps.text) ?? 12) * 3;
      seconds += sets * work + (sets - 1).clamp(0, 30).toInt() * rest + 30;
    }
    return (seconds / 60).ceil().clamp(1, 999).toInt();
  }

  void _addExercise() => setState(() => _exercises.add(_ExerciseDraft()));

  void _moveExercise(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _exercises.length) return;
    setState(() {
      final item = _exercises.removeAt(index);
      _exercises.insert(target, item);
    });
  }

  void _removeExercise(int index) {
    if (_exercises.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Program harus memiliki minimal satu gerakan.')));
      return;
    }
    final removed = _exercises.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  void _save() {
    final name = _nameController.text.trim();
    final exercises = <Map<String, dynamic>>[];
    for (var index = 0; index < _exercises.length; index++) {
      final draft = _exercises[index];
      final exerciseName = draft.name.text.trim();
      final sets = int.tryParse(draft.sets.text) ?? 0;
      final reps = int.tryParse(draft.reps.text) ?? 0;
      final duration = int.tryParse(draft.durationSeconds.text) ?? 0;
      final rest = int.tryParse(draft.restSeconds.text) ?? -1;
      if (exerciseName.isEmpty || sets < 1 || sets > 20 || rest < 0 || rest > 600 ||
          (draft.mode == 'reps' && (reps < 1 || reps > 200)) ||
          (draft.mode == 'time' && (duration < 1 || duration > 3600))) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Periksa nama, set, repetisi/durasi, dan istirahat pada gerakan ${index + 1}.')));
        return;
      }
      exercises.add({
        'name': exerciseName,
        'sets': sets,
        'mode': draft.mode,
        'reps': reps,
        'durationSeconds': duration,
        'restSeconds': rest,
      });
    }
    if (name.isEmpty || _selectedMuscles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama program dan pilih minimal satu kelompok otot.')),
      );
      return;
    }
    if (_useEquipment && _equipmentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tuliskan alat yang digunakan atau pilih tanpa alat.')));
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'name': name,
      'goal': _goal,
      'targetMuscles': _selectedMuscles.toList(),
      'useEquipment': _useEquipment,
      'equipment': _useEquipment ? _equipmentController.text.trim() : '',
      'scheduledDays': _weekdays.where(_selectedDays.contains).toList(),
      'estimatedDurationMinutes': _durationMinutes(),
      'exercises': exercises,
    });
  }

  Widget _numberField(String label, TextEditingController controller, {required int width}) {
    return SizedBox(
      width: width.toDouble(),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialData != null;
    return AlertDialog(
      title: Text(isEditing ? 'Ubah program latihan' : 'Buat program latihan'),
      content: SizedBox(
        width: 480,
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
                  DropdownMenuItem(value: 'Mobilitas dan fleksibilitas', child: Text('Mobilitas dan fleksibilitas')),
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
                    if (selected) { _selectedMuscles.add(muscle); } else { _selectedMuscles.remove(muscle); }
                  }),
                )).toList(),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Menggunakan alat'),
                subtitle: const Text('Matikan untuk program tanpa alat.'),
                value: _useEquipment,
                onChanged: (value) => setState(() => _useEquipment = value),
              ),
              if (_useEquipment) ...[
                TextField(controller: _equipmentController, decoration: const InputDecoration(labelText: 'Alat yang dimiliki/digunakan', hintText: 'Contoh: dumbbell 15 kg, pull-up bar')),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  const Expanded(child: Text('Jadwal mingguan (opsional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                  Text('±${_durationMinutes()} menit', style: const TextStyle(color: warnaOlahraga, fontWeight: FontWeight.w800, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 5, runSpacing: 4, children: _weekdays.map((day) => FilterChip(label: Text(day), selected: _selectedDays.contains(day), onSelected: (value) => setState(() { if (value) { _selectedDays.add(day); } else { _selectedDays.remove(day); } }))).toList()),
              const SizedBox(height: 14),
              const Text('Rangkaian gerakan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 7),
              ..._exercises.asMap().entries.map((entry) {
                final index = entry.key;
                final draft = entry.value;
                return Container(
                  key: ValueKey('exercise-$index'),
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerLow, border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('Gerakan ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          IconButton(visualDensity: VisualDensity.compact, tooltip: 'Naikkan urutan', onPressed: index == 0 ? null : () => _moveExercise(index, -1), icon: const Icon(Icons.arrow_upward, size: 17)),
                          IconButton(visualDensity: VisualDensity.compact, tooltip: 'Turunkan urutan', onPressed: index == _exercises.length - 1 ? null : () => _moveExercise(index, 1), icon: const Icon(Icons.arrow_downward, size: 17)),
                          IconButton(visualDensity: VisualDensity.compact, tooltip: 'Hapus gerakan', onPressed: () => _removeExercise(index), icon: const Icon(Icons.close, size: 17)),
                        ],
                      ),
                      TextField(controller: draft.name, decoration: const InputDecoration(labelText: 'Nama gerakan', isDense: true)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: _numberField('Set', draft.sets, width: 70)),
                          const SizedBox(width: 7),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: draft.mode,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Jenis target', isDense: true),
                              items: const [DropdownMenuItem(value: 'reps', child: Text('Repetisi')), DropdownMenuItem(value: 'time', child: Text('Waktu'))],
                              onChanged: (value) => setState(() => draft.mode = value ?? 'reps'),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(child: _numberField(draft.mode == 'reps' ? 'Repetisi' : 'Detik/set', draft.mode == 'reps' ? draft.reps : draft.durationSeconds, width: 80)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _numberField('Istirahat antar-set (detik)', draft.restSeconds, width: 170),
                    ],
                  ),
                );
              }),
              OutlinedButton.icon(onPressed: _addExercise, icon: const Icon(Icons.add), label: const Text('Tambah gerakan')),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: warnaOlahraga), onPressed: _save, child: Text(isEditing ? 'SIMPAN PERUBAHAN' : 'SIMPAN PROGRAM')),
      ],
    );
  }
}

class WorkoutSessionPage extends StatefulWidget {
  const WorkoutSessionPage({super.key, required this.sessionReference, required this.planName, required this.exercises});

  final DocumentReference<Map<String, dynamic>> sessionReference;
  final String planName;
  final List<Map<String, dynamic>> exercises;

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage> {
  final Stopwatch _stopwatch = Stopwatch()..start();
  Timer? _ticker;
  final Set<int> _completed = {};
  bool _finishing = false;
  bool _paused = false;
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

  void _togglePause() {
    if (_finishing) return;
    setState(() => _paused = !_paused);
    if (_paused) {
      _stopwatch.stop();
      _ticker?.cancel();
      return;
    }
    _stopwatch.start();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds = _stopwatch.elapsed.inSeconds);
    });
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
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _finishing ? null : _togglePause,
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70)),
                  icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                  label: Text(_paused ? 'Lanjutkan timer' : 'Jeda timer'),
                ),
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
              title: Text(entry.value['name']?.toString() ?? 'Gerakan', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(entry.value['mode'] == 'time'
                  ? '${entry.value['sets'] ?? 3} set × ${entry.value['durationSeconds'] ?? 30} detik • Istirahat ${entry.value['restSeconds'] ?? 60} detik'
                  : '${entry.value['sets'] ?? 3} set × ${entry.value['reps'] ?? 12} repetisi • Istirahat ${entry.value['restSeconds'] ?? 60} detik'),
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


class _StrengthCompactNavigationBar extends StatelessWidget {
  const _StrengthCompactNavigationBar({required this.selectedIndex, required this.onChanged});
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  static const List<IconData> _icons = [Icons.home_outlined, Icons.fitness_center_outlined, Icons.person_outline];
  static const List<IconData> _selected = [Icons.home_rounded, Icons.fitness_center_rounded, Icons.person_rounded];
  static const List<String> _labels = ['Beranda', 'Program', 'Saya'];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(color: colors.surface, border: Border(top: BorderSide(color: colors.outlineVariant))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 44,
          child: Row(
            children: List<Widget>.generate(_labels.length, (index) {
              final selected = index == selectedIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => onChanged(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(selected ? _selected[index] : _icons[index], size: 18, color: selected ? colors.primary : colors.onSurfaceVariant),
                      const SizedBox(height: 2),
                      Text(_labels[index], style: TextStyle(fontSize: 8.5, height: 1, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, color: selected ? colors.primary : colors.onSurfaceVariant)),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
