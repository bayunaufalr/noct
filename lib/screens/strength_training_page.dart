import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../features/reminders/reminder_service.dart';
import '../services/backend_service.dart';

class StrengthTrainingPage extends StatefulWidget {
  const StrengthTrainingPage({super.key, required this.profile, this.onBack, this.initialTabIndex = 0, this.quickStart = false});

  final Map<String, dynamic> profile;
  final VoidCallback? onBack;
  final int initialTabIndex;
  final bool quickStart;

  @override
  State<StrengthTrainingPage> createState() => _StrengthTrainingPageState();
}

class _StrengthTrainingPageState extends State<StrengthTrainingPage> {

  @override
  void initState() {
    super.initState();
    if (widget.quickStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startQuickWorkout();
      });
    }
  }

  Future<void> _startQuickWorkout() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CreateWorkoutPlanDialog(quickMode: true),
    );
    if (result == null || !mounted) {
      if (mounted) widget.onBack?.call();
      return;
    }
    final exercises = _normalizeExercises(result['exercises']);
    if (exercises.isEmpty) {
      _showError('Tambahkan minimal satu gerakan.');
      return;
    }
    await _startWorkout(null, result, exercises);
  }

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
      final document = await _plans.add({
        ...result,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': _uid,
        'status': 'active',
      });
      await _syncPlanReminder(document.id, result);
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
      await _syncPlanReminder(document.id, result);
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
      await ReminderService.cancelWeeklyWorkoutReminders(document.id);
      await document.reference.delete();
    } catch (error) {
      _showError('Program gagal dihapus: $error');
    }
  }

  Future<void> _syncPlanReminder(String planId, Map<String, dynamic> data) async {
    try {
      if (data['reminderEnabled'] == true) {
        final weekdays = List<String>.from(data['scheduledDays'] ?? const <String>[]);
        final scheduled = await ReminderService.scheduleWeeklyWorkoutReminders(
          id: planId,
          weekdays: weekdays,
          title: 'Jadwal latihan: ${data['name'] ?? 'Latihan kekuatan'}',
          body: 'Program latihan kekuatan Anda terjadwal hari ini. Buka NOCT untuk melihat gerakan, set, dan repetisi.',
          hour: (data['reminderHour'] as num?)?.toInt() ?? 7,
          minute: (data['reminderMinute'] as num?)?.toInt() ?? 0,
        );
        if (!scheduled && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Program tersimpan, tetapi izin notifikasi belum aktif atau platform ini tidak mendukung pengingat lokal.')),
          );
        }
      } else {
        await ReminderService.cancelWeeklyWorkoutReminders(planId);
      }
    } catch (error) {
      debugPrint('Pengingat latihan kekuatan tidak dapat dijadwalkan: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Program tersimpan, tetapi pengingat perangkat belum berhasil dijadwalkan.')),
        );
      }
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
      final sets = (exercise['sets'] as num?)?.toInt() ?? 2;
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
      backgroundColor: Theme.of(context).colorScheme.surface,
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '${plan['goal'] ?? 'Tujuan belum ditentukan'} • ${(plan['targetMuscles'] as List? ?? const []).join(', ')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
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
                    child: Text('${entry.key + 1}', style: TextStyle(color: warnaOlahraga, fontSize: 11)),
                  ),
                  title: Text(
                    exercise['name'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '$detail • Istirahat ${exercise['restSeconds']} detik',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
              const SizedBox(height: 6),
              Text('Perkiraan durasi: ${_estimateMinutes(exercises)} menit', style: TextStyle(fontWeight: FontWeight.w700, color: warnaOlahraga)),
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
    String? planId,
    Map<String, dynamic> plan,
    List<Map<String, dynamic>> exercises,
  ) async {
    try {
      final session = await _sessions.add({
        if (planId != null) 'planId': planId,
        'source': planId == null ? 'quick_session' : 'saved_program',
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

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      initialIndex: widget.initialTabIndex.clamp(0, 1),
      length: 2,
      child: Builder(
        builder: (pageContext) {
          final controller = DefaultTabController.of(pageContext);
          return Scaffold(
            appBar: AppBar(
              leading: widget.onBack == null
                  ? null
                  : IconButton(
                      tooltip: 'Kembali ke Beranda',
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
              title: const Text('Latihan Kekuatan'),
              bottom: const TabBar(
                tabs: [
                  Tab(icon: Icon(Icons.dashboard_outlined), text: 'Ringkasan'),
                  Tab(icon: Icon(Icons.fitness_center_outlined), text: 'Program'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _SportOverview(
                  profile: widget.profile,
                  plans: _plans,
                  sessions: _sessions,
                  onCreatePlan: _createPlan,
                  onOpenPlans: () => controller.animateTo(1),
                ),
                _WorkoutPlansTab(
                  plans: _plans,
                  onCreatePlan: _createPlan,
                  onOpenPlan: _openPlan,
                  onEditPlan: _editPlan,
                  onDeletePlan: _deletePlan,
                ),
              ],
            ),
          );
        },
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
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MODE OLAHRAGA AKTIF', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(
                'Selamat datang,\n${name?.isNotEmpty == true ? name : 'Atlet NOCT'}',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 23, height: 1.2, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text('Susun latihan, jalankan program, dan catat progres Anda.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45)),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                ),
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
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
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
              Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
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
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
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

  String _goalLabel(String? value) {
    switch (value) {
      case 'Mengembangkan massa otot':
        return 'Kekuatan dan fungsi otot';
      case 'Daya tahan dan kebugaran':
        return 'Daya tahan otot dan kebugaran';
      default:
        return value?.trim().isNotEmpty == true ? value! : 'Tujuan belum diatur';
    }
  }

  int _estimateMinutes(List<dynamic> raw) {
    var seconds = 0;
    for (final item in raw) {
      final exercise = item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{};
      final sets = (exercise['sets'] as num?)?.toInt() ?? 2;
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
                child: SizedBox(
                  width: (MediaQuery.sizeOf(context).width - 36).clamp(240, 1200).toDouble(),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Program latihan',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: onCreatePlan,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Buat'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (docs.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.fitness_center_outlined,
                          size: 48,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada program latihan',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Buat program sendiri: pilih tujuan, beberapa kelompok otot, alat, gerakan, set, repetisi, dan jadwal mingguan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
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
                      child: InkWell(
                        onTap: () => onOpenPlan(document),
                        borderRadius: BorderRadius.circular(13),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                                child: Icon(Icons.fitness_center, color: Theme.of(context).colorScheme.onSurface),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      data['name']?.toString() ?? 'Program latihan',
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          flex: 5,
                                          child: Text(
                                            _goalLabel(data['goal']?.toString()),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          flex: 4,
                                          child: Text(
                                            muscles.isEmpty ? 'Otot belum dipilih' : muscles.join(', '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.end,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 2,
                                      children: [
                                        Text(
                                          '${exercises.length} gerakan',
                                          maxLines: 1,
                                          style: TextStyle(fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                        ),
                                        Text(
                                          '±$duration menit',
                                          maxLines: 1,
                                          style: TextStyle(fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                        ),
                                        if (days.isNotEmpty)
                                          Text(
                                            days.join(', '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              PopupMenuButton<String>(
                                padding: EdgeInsets.zero,
                                iconSize: 20,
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
                            ],
                          ),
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
    int sets = 2,
    int reps = 10,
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
  const _CreateWorkoutPlanDialog({this.initialData, this.quickMode = false});
  final Map<String, dynamic>? initialData;
  final bool quickMode;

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
  String _goal = 'Kekuatan dan fungsi otot';
  bool _useEquipment = false;
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 7, minute: 0);

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    if (data == null) {
      _nameController.text = widget.quickMode ? 'Latihan bebas' : '';
      _exercises.add(_ExerciseDraft(name: widget.quickMode ? '' : 'Bench Dips', sets: 2, reps: 10));
      if (!widget.quickMode) _selectedMuscles.addAll(['Dada', 'Trisep']);
      return;
    }
    _nameController.text = data['name']?.toString() ?? '';
    _equipmentController.text = data['equipment']?.toString() ?? '';
    _useEquipment = data['useEquipment'] == true || _equipmentController.text.isNotEmpty;
    final savedGoal = data['goal']?.toString() ?? '';
    const supportedGoals = <String>{
      'Kekuatan dan fungsi otot',
      'Meningkatkan kekuatan',
      'Daya tahan otot dan kebugaran',
      'Meningkatkan kemampuan lari',
      'Kebugaran umum',
      'Mobilitas dan fleksibilitas',
    };
    if (savedGoal == 'Mengembangkan massa otot') {
      _goal = 'Kekuatan dan fungsi otot';
    } else if (savedGoal == 'Daya tahan dan kebugaran') {
      _goal = 'Daya tahan otot dan kebugaran';
    } else if (supportedGoals.contains(savedGoal)) {
      _goal = savedGoal;
    }
    _selectedMuscles.addAll(List<String>.from(data['targetMuscles'] ?? const <String>[]));
    _selectedDays.addAll(List<String>.from(data['scheduledDays'] ?? const <String>[]));
    _reminderEnabled = data['reminderEnabled'] == true;
    _reminderTime = TimeOfDay(
      hour: ((data['reminderHour'] as num?)?.toInt() ?? 7).clamp(0, 23).toInt(),
      minute: ((data['reminderMinute'] as num?)?.toInt() ?? 0).clamp(0, 59).toInt(),
    );
    final rawExercises = data['exercises'] as List? ?? const [];
    for (final raw in rawExercises) {
      if (raw is Map) {
        final exercise = Map<String, dynamic>.from(raw);
        _exercises.add(_ExerciseDraft(
          name: exercise['name']?.toString() ?? '',
          sets: (exercise['sets'] as num?)?.toInt() ?? 2,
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

  void _addExercise() => setState(() => _exercises.add(_ExerciseDraft(sets: 2, reps: 10)));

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
      if (exerciseName.isEmpty || sets < 1 || sets > 4 || rest < 60 || rest > 180 ||
          (draft.mode == 'reps' && (reps < 8 || reps > 12)) ||
          (draft.mode == 'time' && (duration < 10 || duration > 60))) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gerakan ${index + 1}: gunakan 1–4 set, 8–12 repetisi atau 10–60 detik, serta istirahat 60–180 detik.')));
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
    if ((!widget.quickMode && name.isEmpty) || (!widget.quickMode && _selectedMuscles.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama program dan pilih minimal satu kelompok otot.')),
      );
      return;
    }
    if (_useEquipment && _equipmentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tuliskan alat yang digunakan atau pilih tanpa alat.')));
      return;
    }
    if (_reminderEnabled && _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih minimal satu hari untuk mengaktifkan pengingat mingguan.')));
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'name': name.isEmpty ? 'Latihan bebas' : name,
      'goal': _goal,
      'targetMuscles': _selectedMuscles.toList(),
      'useEquipment': _useEquipment,
      'equipment': _useEquipment ? _equipmentController.text.trim() : '',
      'scheduledDays': _weekdays.where(_selectedDays.contains).toList(),
      'reminderEnabled': !widget.quickMode && _reminderEnabled,
      'reminderHour': _reminderTime.hour,
      'reminderMinute': _reminderTime.minute,
      'estimatedDurationMinutes': _durationMinutes(),
      'exercises': exercises,
    });
  }

  Future<void> _chooseReminderTime() async {
    final picked = await showTimePicker(context: context, initialTime: _reminderTime);
    if (picked != null && mounted) setState(() => _reminderTime = picked);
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
      title: Text(widget.quickMode ? 'Pilih gerakan untuk sesi ini' : (isEditing ? 'Ubah program latihan' : 'Buat program latihan')),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(controller: _nameController, readOnly: widget.quickMode, decoration: InputDecoration(labelText: widget.quickMode ? 'Nama sesi' : 'Nama program', hintText: 'Contoh: Upper Body A')),
              const SizedBox(height: 12),
              if (!widget.quickMode) DropdownButtonFormField<String>(
                initialValue: _goal,
                decoration: const InputDecoration(labelText: 'Tujuan latihan'),
                items: const [
                  DropdownMenuItem(value: 'Kekuatan dan fungsi otot', child: Text('Kekuatan dan fungsi otot')),
                  DropdownMenuItem(value: 'Meningkatkan kekuatan', child: Text('Meningkatkan kekuatan')),
                  DropdownMenuItem(value: 'Daya tahan otot dan kebugaran', child: Text('Daya tahan otot dan kebugaran')),
                  DropdownMenuItem(value: 'Meningkatkan kemampuan lari', child: Text('Meningkatkan kemampuan lari')),
                  DropdownMenuItem(value: 'Kebugaran umum', child: Text('Kebugaran umum')),
                  DropdownMenuItem(value: 'Mobilitas dan fleksibilitas', child: Text('Mobilitas dan fleksibilitas')),
                ],
                onChanged: (value) => setState(() => _goal = value ?? _goal),
              ),
              const SizedBox(height: 14),
              if (!widget.quickMode) ...[
                const Text('Kelompok otot (bisa lebih dari satu)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _muscleOptions.map((muscle) => FilterChip(
                    label: Text(muscle),
                    selected: _selectedMuscles.contains(muscle),
                    selectedColor: Theme.of(context).colorScheme.primaryContainer,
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
                  TextField(controller: _equipmentController, decoration: const InputDecoration(labelText: 'Alat yang dimiliki/digunakan', hintText: 'Contoh: dumbbell, pull-up bar')),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    const Expanded(child: Text('Jadwal mingguan (opsional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                    Text('±${_durationMinutes()} menit', style: TextStyle(color: warnaOlahraga, fontWeight: FontWeight.w800, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 5, runSpacing: 4, children: _weekdays.map((day) => FilterChip(label: Text(day), selected: _selectedDays.contains(day), onSelected: (value) => setState(() { if (value) { _selectedDays.add(day); } else { _selectedDays.remove(day); } }))).toList()),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pengingat program latihan'),
                  subtitle: const Text('Notifikasi lokal pada hari latihan yang dipilih.'),
                  value: _reminderEnabled,
                  onChanged: (value) => setState(() => _reminderEnabled = value),
                ),
                if (_reminderEnabled)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.access_time_rounded),
                    title: const Text('Waktu pengingat'),
                    subtitle: Text(_reminderTime.format(context)),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: _chooseReminderTime,
                  ),
                const SizedBox(height: 14),
              ] else ...[
                Text('Pilih atau tulis gerakan yang akan dilakukan sekarang. Sesi ini tidak disimpan sebagai program.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, height: 1.4)),
                const SizedBox(height: 12),
              ],
              const Text('Rangkaian gerakan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              Text(
                'Utamakan teknik yang benar dan gerakan terkendali. Mulai dari beban ringan; jangan mengejar repetisi saat bentuk gerakan mulai rusak.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11, height: 1.35),
              ),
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
        FilledButton(style: FilledButton.styleFrom(backgroundColor: warnaOlahraga), onPressed: _save, child: Text(widget.quickMode ? 'MULAI SESI' : (isEditing ? 'SIMPAN PERUBAHAN' : 'SIMPAN PROGRAM'))),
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
      appBar: AppBar(title: Text(widget.planName)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                Text('WAKTU LATIHAN', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.72), letterSpacing: 1.2, fontSize: 11)),
                const SizedBox(height: 8),
                Text(_time, style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 38, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text('${_completed.length} dari ${widget.exercises.length} gerakan selesai', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.72))),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _finishing ? null : _togglePause,
                  style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.onPrimary, side: BorderSide(color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.65))),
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
            color: Theme.of(context).colorScheme.surface,
            child: CheckboxListTile(
              value: _completed.contains(entry.key),
              activeColor: Theme.of(context).colorScheme.primary,
              title: Text(entry.value['name']?.toString() ?? 'Gerakan', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(entry.value['mode'] == 'time'
                  ? '${entry.value['sets'] ?? 3} set × ${entry.value['durationSeconds'] ?? 30} detik • Istirahat ${entry.value['restSeconds'] ?? 60} detik'
                  : '${entry.value['sets'] ?? 3} set × ${entry.value['reps'] ?? 12} repetisi • Istirahat ${entry.value['restSeconds'] ?? 60} detik'),
              onChanged: _finishing ? null : (value) => _toggleExercise(entry.key, value == true),
            ),
          )),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary, foregroundColor: Theme.of(context).colorScheme.onPrimary, minimumSize: const Size.fromHeight(50)),
            onPressed: _finishing ? null : _finish,
            icon: const Icon(Icons.flag_outlined),
            label: Text(_finishing ? 'Menyimpan...' : 'Selesaikan sesi latihan'),
          ),
        ],
      ),
    );
  }
}
