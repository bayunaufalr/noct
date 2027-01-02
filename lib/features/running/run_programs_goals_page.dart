import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/noct_account_service.dart';
import '../reminders/reminder_service.dart';
import 'activity_setup_page.dart';
import 'models/run_session.dart';
import 'services/run_history_repository.dart';
import 'services/running_goal_math.dart';

class RunProgramsGoalsPage extends StatefulWidget {
  const RunProgramsGoalsPage({
    super.key,
    required this.profile,
    required this.onStart,
  });

  final Map<String, dynamic> profile;
  final ValueChanged<ActivityStartConfig> onStart;

  @override
  State<RunProgramsGoalsPage> createState() => _RunProgramsGoalsPageState();
}

class _RunProgramsGoalsPageState extends State<RunProgramsGoalsPage> {
  String get _uid => widget.profile['user_id']?.toString() ??
      NoctAccountService.auth.currentUser?.uid ?? '';

  CollectionReference<Map<String, dynamic>> get _plans =>
      NoctAccountService.db.collection('users').doc(_uid).collection('runningPlans');

  DocumentReference<Map<String, dynamic>> get _goal =>
      NoctAccountService.db.collection('users').doc(_uid)
          .collection('runningGoals').doc('main');

  DocumentReference<Map<String, dynamic>> get _strengthGoal =>
      NoctAccountService.db.collection('users').doc(_uid)
          .collection('strengthGoals').doc('weekly');

  bool _loadingProgress = true;
  int _estimated12MinuteMeters = 0;
  int _measured12MinuteMeters = 0;
  int _strengthSessionsThisWeek = 0;
  int _strengthExercisesThisWeek = 0;
  int _strengthPlannedSetsThisWeek = 0;
  int _strengthTargetSessionsPerWeek = 2;
  int _runTargetMeters = 3000;
  int _runTargetSeconds = 720;
  String? _progressError;

  static const List<Map<String, dynamic>> _templates = [
    {
      'id': 'easy-foundation',
      'name': 'Fondasi lari santai',
      'goal': 'Membangun kebiasaan dan daya tahan dasar',
      'description': 'Lari ringan dengan tempo yang masih memungkinkan berbicara dalam kalimat. Pemanasan dan pendinginan dilakukan sebelum/sesudah sesi.',
      'warmupMinutes': 5,
      'workSeconds': 0,
      'recoverySeconds': 0,
      'repetitions': 1,
      'cooldownMinutes': 5,
      'durationMinutes': 25,
      'effort': 'Ringan–sedang',
    },
    {
      'id': 'fartlek-1-2',
      'name': 'Fartlek terarah',
      'goal': 'Variasi kecepatan secara terkendali',
      'description': '6 pengulangan: 1 menit lebih cepat pada usaha terkendali, lalu 2 menit joging/jalan ringan. Jangan sprint maksimal.',
      'warmupMinutes': 8,
      'workSeconds': 60,
      'recoverySeconds': 120,
      'repetitions': 6,
      'cooldownMinutes': 8,
      'durationMinutes': 34,
      'effort': 'Terkendali · RPE sekitar 6/10',
    },
    {
      'id': 'aerobic-interval-2',
      'name': 'Interval aerobik bertahap',
      'goal': 'Variasi usaha untuk mengembangkan kapasitas aerobik secara bertahap',
      'description': '4 pengulangan: 2 menit pada usaha sedang-kuat yang tetap terkendali, diselingi 2–3 menit joging/jalan ringan. Ini latihan interval aerobik, bukan tes VO₂max dan bukan sprint maksimal. Kurangi ulangan atau pilih lari ringan bila belum nyaman.',
      'warmupMinutes': 10,
      'workSeconds': 120,
      'recoverySeconds': 150,
      'repetitions': 4,
      'cooldownMinutes': 8,
      'durationMinutes': 34,
      'effort': 'Terkendali · RPE sekitar 6/10',
    },
    {
      'id': 'aerobic-interval-4x3',
      'name': 'Interval aerobik terarah 4 × 3 menit',
      'goal': 'Melatih kebugaran kardiorespirasi secara bertahap',
      'description': 'Pilihan interval terarah yang terinspirasi dari format interval Norwegia, tetapi dibuat lebih moderat dan bukan protokol Norwegian 4×4 penuh. Lakukan 4 ulangan selama 3 menit pada usaha agak berat namun tetap terkendali; di antara ulangan, jalan atau joging ringan selama 3 menit. Gunakan talk test: masih mampu mengucapkan frasa pendek. Bukan sprint, bukan tes maksimal, dan tidak menjanjikan kenaikan VO₂max. Gunakan hanya setelah memiliki kebiasaan lari dasar dan dengan arahan pelatih/orang dewasa. Hentikan sesi bila muncul pusing, nyeri, atau sesak yang tidak biasa.',
      'warmupMinutes': 10,
      'workSeconds': 180,
      'recoverySeconds': 180,
      'repetitions': 4,
      'cooldownMinutes': 8,
      'durationMinutes': 39,
      'effort': 'Sedang-kuat terkendali · talk test',
      'supervisionNote': 'Latihan interval terarah; perlu penyesuaian kemampuan dan pendampingan.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    if (_uid.isEmpty) {
      if (mounted) setState(() { _loadingProgress = false; });
      return;
    }
    try {
      final results = await Future.wait([
        RunHistoryRepository.instance.getAll(limit: 200),
        _goal.get(),
        _strengthGoal.get(),
        NoctAccountService.db.collection('users').doc(_uid)
            .collection('workoutSessions').get(),
      ]);
      final sessions = results[0] as List<RunSession>;
      final goalSnapshot = results[1] as DocumentSnapshot<Map<String, dynamic>>;
      final strengthGoalSnapshot = results[2] as DocumentSnapshot<Map<String, dynamic>>;
      final workoutSnapshot = results[3] as QuerySnapshot<Map<String, dynamic>>;
      int estimated = 0;
      for (final session in sessions) {
        if (session.activityType != RunActivityType.run) continue;
        final seconds = session.movingTime.inSeconds > 0
            ? session.movingTime.inSeconds
            : session.elapsed.inSeconds;
        if (seconds < 600 || seconds > 1800 || session.distanceMeters <= 0) continue;
        final estimate = RunningGoalMath.estimate12MinuteDistance(
          distanceMeters: session.distanceMeters.round(),
          elapsedSeconds: seconds,
        );
        if (estimate != null && estimate > estimated) estimated = estimate;
      }
      final goalData = goalSnapshot.data() ?? <String, dynamic>{};
      final measured = (goalData['bestMeasuredMeters'] as num?)?.toInt() ?? 0;
      final targetMeters = (goalData['targetMeters'] as num?)?.toInt() ?? 3000;
      final targetSeconds = (goalData['targetSeconds'] as num?)?.toInt() ?? 720;
      final strengthTarget = ((strengthGoalSnapshot.data()?['sessionsPerWeek'] as num?)?.toInt() ?? 2).clamp(1, 3).toInt();
      final cutoff = DateTime.now().subtract(const Duration(days: 7));
      final recentStrengthDocs = workoutSnapshot.docs.where((doc) {
        final data = doc.data();
        if (data['status'] != 'completed') return false;
        final rawDate = data['endedAt'] ?? data['startedAt'];
        final date = rawDate is Timestamp
            ? rawDate.toDate()
            : rawDate is String ? DateTime.tryParse(rawDate) : null;
        return date != null && date.isAfter(cutoff);
      }).toList(growable: false);
      var completedExercises = 0;
      var plannedSets = 0;
      for (final doc in recentStrengthDocs) {
        final data = doc.data();
        final exercises = data['exercises'] is List
            ? data['exercises'] as List
            : const <dynamic>[];
        final completedIndexes = (data['completedIndexes'] as List? ?? const <dynamic>[])
            .whereType<num>()
            .map((index) => index.toInt())
            .toSet();
        for (final index in completedIndexes) {
          if (index < 0 || index >= exercises.length) continue;
          final exercise = exercises[index];
          if (exercise is! Map) continue;
          completedExercises++;
          plannedSets += ((exercise['sets'] as num?)?.toInt() ?? 0).clamp(0, 20);
        }
      }
      if (!mounted) return;
      setState(() {
        _estimated12MinuteMeters = estimated;
        _measured12MinuteMeters = measured;
        _runTargetMeters = targetMeters.clamp(100, 20000).toInt();
        _runTargetSeconds = targetSeconds.clamp(60, 7200).toInt();
        _strengthTargetSessionsPerWeek = strengthTarget;
        _strengthSessionsThisWeek = recentStrengthDocs.length;
        _strengthExercisesThisWeek = completedExercises;
        _strengthPlannedSetsThisWeek = plannedSets;
        _loadingProgress = false;
        _progressError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingProgress = false;
        _progressError = error.toString();
      });
    }
  }

  Future<void> _saveTemplate(Map<String, dynamic> template) async {
    try {
      final data = <String, dynamic>{
        ...template,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': _uid,
        'source': 'built_in_template',
      }..remove('id');
      final ref = await _plans.add(data);
      final scheduledAt = data['scheduledAt'];
      if (scheduledAt is Timestamp) {
        final scheduled = await ReminderService.schedulePlanReminder(
          kind: 'run',
          id: ref.id,
          title: 'Jadwal lari: ${template['name']}',
          body: template['description']?.toString() ?? 'Program lari terjadwal.',
          scheduledAt: scheduledAt.toDate(),
        );
        if (!scheduled && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Program tersimpan, tetapi pengingat belum dijadwalkan. Periksa izin notifikasi.')),
          );
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Program lari disimpan.')),
        );
      }
    } catch (error) {
      _showError('Program lari gagal disimpan: $error');
    }
  }

  Future<void> _createCustomPlan() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _RunPlanEditorDialog(),
    );
    if (result == null) return;
    try {
      final payload = <String, dynamic>{
        ...result,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': _uid,
        'source': 'custom',
      };
      final ref = await _plans.add(payload);
      final scheduledAt = result['scheduledAt'];
      if (scheduledAt is Timestamp) {
        final scheduled = await ReminderService.schedulePlanReminder(
          kind: 'run',
          id: ref.id,
          title: 'Jadwal lari: ${result['name']}',
          body: result['description']?.toString() ?? 'Program lari terjadwal.',
          scheduledAt: scheduledAt.toDate(),
        );
        if (!scheduled && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Program tersimpan, tetapi pengingat belum dijadwalkan. Periksa izin notifikasi.')),
          );
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Program lari custom berhasil disimpan.')),
        );
      }
    } catch (error) {
      _showError('Program lari belum tersimpan: $error');
    }
  }

  void _startPlan(Map<String, dynamic> data) {
    final work = (data['workSeconds'] as num?)?.toInt() ?? 0;
    final recovery = (data['recoverySeconds'] as num?)?.toInt() ?? 0;
    final reps = (data['repetitions'] as num?)?.toInt() ?? 1;
    final interval = work > 0 && recovery > 0
        ? IntervalRunPlan(
            workSeconds: work,
            recoverySeconds: recovery,
            repetitions: reps.clamp(1, 12).toInt(),
          )
        : null;
    final warmup = (data['warmupMinutes'] as num?)?.toInt() ?? 8;
    final cooldown = (data['cooldownMinutes'] as num?)?.toInt() ?? 8;
    final totalMinutes = warmup + cooldown + (interval == null ? 20 : (interval.totalSeconds / 60).ceil());
    widget.onStart(ActivityStartConfig(
      activityType: RunActivityType.run,
      environment: RunEnvironment.outdoor,
      intervalPlan: interval,
      paceNotificationsEnabled: false,
      targetDurationMinutes: totalMinutes,
      plannedWorkoutTitle: data['name']?.toString() ?? 'Program lari',
      plannedWorkoutDescription: 'Pemanasan $warmup menit. ${data['description'] ?? ''} Pendinginan $cooldown menit. Usaha: ${data['effort'] ?? 'terkendali'}.',
      activityDetails: 'Program lari: ${data['name'] ?? 'Latihan'}. Pemanasan $warmup menit, pendinginan $cooldown menit.',
    ));
  }

  Future<void> _deletePlan(QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    try {
      await ReminderService.cancelPlanReminder(kind: 'run', id: doc.id);
      await doc.reference.delete();
    } catch (error) {
      _showError('Program tidak dapat dihapus: $error');
    }
  }

  String _formatPace(int secondsPerKm) {
    if (secondsPerKm <= 0) return '--:--';
    return '${(secondsPerKm ~/ 60).toString()}:${(secondsPerKm % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _editStrengthGoal() async {
    int selected = _strengthTargetSessionsPerWeek;
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Target latihan kekuatan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Pilih target sesi selesai dalam satu minggu. Pisahkan hari latihan dengan waktu pemulihan.'),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: selected,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('1 sesi/minggu')),
                  DropdownMenuItem(value: 2, child: Text('2 sesi/minggu')),
                  DropdownMenuItem(value: 3, child: Text('3 sesi/minggu')),
                ],
                onChanged: (value) => setDialogState(() => selected = value ?? 2),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('BATAL')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, selected), child: const Text('SIMPAN')),
          ],
        ),
      ),
    );
    if (result == null) return;
    try {
      await _strengthGoal.set({
        'sessionsPerWeek': result,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _loadProgress();
    } catch (error) {
      _showError('Target latihan belum tersimpan: $error');
    }
  }

  Future<void> _editRunGoal() async {
    final distance = TextEditingController(text: '$_runTargetMeters');
    final minutes = TextEditingController(text: '${_runTargetSeconds ~/ 60}');
    final seconds = TextEditingController(text: '${_runTargetSeconds % 60}'.padLeft(2, '0'));
    final result = await showDialog<Map<String, int>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Atur target lari'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: distance, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Jarak target (meter)')),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: minutes, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Menit'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: seconds, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Detik'))),
              ]),
              const SizedBox(height: 8),
              const Text('Contoh 3.000 m dalam 12 menit. Target ini dipakai untuk menghitung pace dan progres, bukan jaminan hasil seleksi.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('BATAL')),
          FilledButton(
            onPressed: () {
              final d = int.tryParse(distance.text.trim());
              final m = int.tryParse(minutes.text.trim());
              final sec = int.tryParse(seconds.text.trim());
              if (d == null || m == null || sec == null || d < 100 || d > 20000 || m < 1 || m > 120 || sec < 0 || sec > 59) return;
              Navigator.pop(dialogContext, {'distance': d, 'duration': m * 60 + sec});
            },
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
    distance.dispose(); minutes.dispose(); seconds.dispose();
    if (result == null) return;
    try {
      await _goal.set({
        'targetMeters': result['distance'],
        'targetSeconds': result['duration'],
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _loadProgress();
    } catch (error) {
      _showError('Target lari belum tersimpan: $error');
    }
  }

  Future<void> _record12MinuteResult() async {
    final controller = TextEditingController(
      text: _measured12MinuteMeters > 0 ? '$_measured12MinuteMeters' : '',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Catat hasil tes 12 menit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Jarak terukur (meter)',
            hintText: 'Contoh: 2400',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('BATAL')),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < 100 || value > 20000) return;
              Navigator.pop(dialogContext, value);
            },
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    try {
      await _goal.set({
        'bestMeasuredMeters': result > _measured12MinuteMeters ? result : _measured12MinuteMeters,
        'targetMeters': _runTargetMeters,
        'targetSeconds': _runTargetSeconds,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _loadProgress();
    } catch (error) {
      _showError('Hasil tes belum tersimpan: $error');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _templateCard(Map<String, dynamic> template) {
    final colors = Theme.of(context).colorScheme;
    final int work = (template['workSeconds'] as num?)?.toInt() ?? 0;
    final int recovery = (template['recoverySeconds'] as num?)?.toInt() ?? 0;
    final int reps = (template['repetitions'] as num?)?.toInt() ?? 1;
    final String intervalText = work == 0
        ? '${template['durationMinutes']} menit lari ringan'
        : '$reps × ${(work / 60).toStringAsFixed(work % 60 == 0 ? 0 : 1)} menit · ${(recovery / 60).toStringAsFixed(recovery % 60 == 0 ? 0 : 1)} menit pemulihan';
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(template['name'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            Text(template['goal'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 8),
            Text(intervalText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(
              'Pemanasan ${template['warmupMinutes']} menit · Pendinginan ${template['cooldownMinutes']} menit · ${template['effort']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
            ),
            const SizedBox(height: 8),
            Text(template['description'].toString(), maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.4, fontSize: 12)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _saveTemplate(template),
                  icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                  label: const Text('Simpan program'),
                ),
                FilledButton.icon(
                  onPressed: () => _startPlan(template),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Mulai'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _programTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Program lari', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
            FilledButton.icon(onPressed: _createCustomPlan, icon: const Icon(Icons.add, size: 18), label: const Text('Buat sendiri')),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Program dan progres dihitung langsung di perangkat. Interval aerobik dibuat bertahap dan bukan protokol maksimal; pilih intensitas yang masih terkendali dan sisakan tenaga untuk pemulihan.',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
        ),
        const SizedBox(height: 14),
        const Text('Template program', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 8),
        for (final template in _templates) _templateCard(template),
        const SizedBox(height: 8),
        const Text('Program tersimpan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 8),
        if (_uid.isEmpty)
          const Text('Masuk ke akun untuk menyimpan program lari.')
        else
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _plans.orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text('Program tersimpan tidak dapat dimuat: ${snapshot.error}');
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Text('Belum ada program tersimpan. Simpan template atau buat program sendiri.');
              return Column(
                children: docs.map((doc) {
                  final data = doc.data();
                  return Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      title: Text(data['name']?.toString() ?? 'Program lari', maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(data['description']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'start') _startPlan(data);
                          if (value == 'delete') _deletePlan(doc);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'start', child: Text('Mulai program')),
                          PopupMenuItem(value: 'delete', child: Text('Hapus')),
                        ],
                      ),
                      onTap: () => _startPlan(data),
                    ),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _goalTab() {
    final int best = _measured12MinuteMeters > _estimated12MinuteMeters
        ? _measured12MinuteMeters
        : _estimated12MinuteMeters;
    final double progress = RunningGoalMath.progressPercent(currentMeters: best, targetMeters: _runTargetMeters);
    final bool measuredIsBest = _measured12MinuteMeters >= _estimated12MinuteMeters && _measured12MinuteMeters > 0;
    return RefreshIndicator(
      onRefresh: _loadProgress,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_progressError != null)
            Card(child: Padding(padding: const EdgeInsets.all(12), child: Text('Sebagian progres belum dapat dimuat: $_progressError'))),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Target lari 12 menit', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 4),
                  Text(
                    'Target ini tolok ukur opsional. Tes dengan usaha tinggi sebaiknya dilakukan di lintasan terukur bersama pelatih/orang dewasa, bukan diulang setiap hari.',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11, height: 1.35),
                  ),
                  const SizedBox(height: 6),
                  Text('${_runTargetMeters.toString()} meter dalam ${(_runTargetSeconds ~/ 60).toString().padLeft(2, '0')}:${(_runTargetSeconds % 60).toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text('Pace rata-rata: ${_formatPace(RunningGoalMath.targetPaceSecondsPerKm(targetDistanceMeters: _runTargetMeters, targetDurationSeconds: _runTargetSeconds) ?? 0)}/km · ${RunningGoalMath.targetSpeedKmh(targetDistanceMeters: _runTargetMeters, targetDurationSeconds: _runTargetSeconds)!.toStringAsFixed(1)} km/jam', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                  const SizedBox(height: 16),
                  if (_loadingProgress)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Progres menuju target', style: TextStyle(fontWeight: FontWeight.w700)),
                        Text('${(progress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                      ],
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(value: progress, minHeight: 12),
                    ),
                    const SizedBox(height: 8),
                    Text('Hasil terbaik: $best m / $_runTargetMeters m', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      measuredIsBest
                          ? 'Berdasarkan hasil tes 12 menit yang Anda catat.'
                          : 'Perkiraan dari sesi lari 10–30 menit (rumus Riegel), bukan hasil tes. GPS dan pace latihan dapat meleset; catat tes 12 menit di lintasan terukur untuk perbandingan yang lebih baik.',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _record12MinuteResult,
                        icon: const Icon(Icons.edit_note_rounded),
                        label: const Text('Catat hasil tes 12 menit'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _editRunGoal,
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Atur target'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Progres latihan otot / kekuatan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 5),
                  Text('Konsistensi 7 hari: $_strengthSessionsThisWeek / $_strengthTargetSessionsPerWeek sesi selesai', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: (_strengthSessionsThisWeek / _strengthTargetSessionsPerWeek).clamp(0.0, 1.0).toDouble(), minHeight: 10),
                  const SizedBox(height: 8),
                  Text('Checklist yang selesai: $_strengthExercisesThisWeek gerakan • $_strengthPlannedSetsThisWeek set terencana', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: _editStrengthGoal, icon: const Icon(Icons.tune_rounded, size: 16), label: const Text('Atur target mingguan'))),
                  const SizedBox(height: 6),
                  Text('Angka gerakan/set berasal dari program yang dicentang selesai; ini mencatat konsistensi latihan, bukan ukuran langsung pertumbuhan otot atau kekuatan maksimal. Pisahkan hari latihan dengan waktu pemulihan.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Catatan: GPS dapat meleset pada lintasan pendek. Gunakan lintasan yang jaraknya sudah diukur untuk tes 12 menit. Estimasi dari sesi latihan bukan prediksi hasil tes resmi.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Program lari & target'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.route_outlined), text: 'Program'),
              Tab(icon: Icon(Icons.flag_outlined), text: 'Target & progres'),
            ],
          ),
        ),
        body: TabBarView(children: [_programTab(), _goalTab()]),
      ),
    );
  }
}

class _RunPlanEditorDialog extends StatefulWidget {
  const _RunPlanEditorDialog();

  @override
  State<_RunPlanEditorDialog> createState() => _RunPlanEditorDialogState();
}

class _RunPlanEditorDialogState extends State<_RunPlanEditorDialog> {
  final _name = TextEditingController(text: 'Interval lari custom');
  final _description = TextEditingController(text: 'Lakukan dengan usaha terkendali, bukan sprint maksimal.');
  final _work = TextEditingController(text: '120');
  final _recovery = TextEditingController(text: '150');
  final _reps = TextEditingController(text: '4');
  final _warmup = TextEditingController(text: '10');
  final _cooldown = TextEditingController(text: '8');
  DateTime? _scheduledAt;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _work.dispose();
    _recovery.dispose();
    _reps.dispose();
    _warmup.dispose();
    _cooldown.dispose();
    super.dispose();
  }

  Future<void> _chooseSchedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _scheduledAt == null ? const TimeOfDay(hour: 7, minute: 0) : TimeOfDay.fromDateTime(_scheduledAt!),
    );
    if (time == null || !mounted) return;
    setState(() => _scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  void _submit() {
    final work = int.tryParse(_work.text.trim()) ?? 0;
    final recovery = int.tryParse(_recovery.text.trim()) ?? 0;
    final reps = int.tryParse(_reps.text.trim()) ?? 0;
    final warmup = int.tryParse(_warmup.text.trim()) ?? 0;
    final cooldown = int.tryParse(_cooldown.text.trim()) ?? 0;
    final bool invalidInterval = work == 0
        ? recovery != 0
        : work < 30 || work > 180 || recovery < work || recovery > 360;
    if (_name.text.trim().isEmpty || invalidInterval || reps < 1 || reps > 6 || warmup < 5 || warmup > 15 || cooldown < 5 || cooldown > 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gunakan pemanasan/pendinginan 5–15 menit, maksimal 6 ulangan, dan interval terkendali 30–180 detik dengan pemulihan minimal sama lama.',
          ),
        ),
      );
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'name': _name.text.trim(),
      'goal': 'Program lari custom',
      'description': _description.text.trim(),
      'warmupMinutes': warmup,
      'workSeconds': work,
      'recoverySeconds': recovery,
      'repetitions': reps,
      'cooldownMinutes': cooldown,
      'durationMinutes': warmup + cooldown + (work == 0 ? 20 : ((work + recovery) * reps / 60).ceil()),
      'effort': 'Terkendali',
      'scheduledAt': _scheduledAt == null ? null : Timestamp.fromDate(_scheduledAt!),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buat program lari sendiri'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama program')),
              const SizedBox(height: 8),
              TextField(controller: _description, maxLines: 3, decoration: const InputDecoration(labelText: 'Petunjuk sesi')),
              const SizedBox(height: 5),
              Text(
                'Program interval dibuat bertahap: 30–180 detik usaha terkendali, pemulihan minimal sama lama, maksimal 6 ulangan. Bukan sprint maksimal.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11, height: 1.35),
              ),
              const SizedBox(height: 8),
              Row(children: [Expanded(child: TextField(controller: _work, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kerja (detik)'))), const SizedBox(width: 8), Expanded(child: TextField(controller: _recovery, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pemulihan (detik)')))]),
              const SizedBox(height: 8),
              Row(children: [Expanded(child: TextField(controller: _reps, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pengulangan'))), const SizedBox(width: 8), Expanded(child: TextField(controller: _warmup, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pemanasan (menit)'))), const SizedBox(width: 8), Expanded(child: TextField(controller: _cooldown, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pendinginan (menit)')))]),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Jadwalkan pengingat'),
                subtitle: Text(_scheduledAt == null ? 'Opsional' : '${_scheduledAt!.day}/${_scheduledAt!.month}/${_scheduledAt!.year} ${_scheduledAt!.hour.toString().padLeft(2, '0')}:${_scheduledAt!.minute.toString().padLeft(2, '0')}'),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: _chooseSchedule,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('BATAL')),
        FilledButton(onPressed: _submit, child: const Text('SIMPAN PROGRAM')),
      ],
    );
  }
}
