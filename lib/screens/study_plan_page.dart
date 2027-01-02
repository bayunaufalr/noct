import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../features/reminders/reminder_service.dart';
import '../services/noct_account_service.dart';

class StudyPlanPage extends StatefulWidget {
  const StudyPlanPage({super.key, required this.profile});
  final Map<String, dynamic> profile;

  @override
  State<StudyPlanPage> createState() => _StudyPlanPageState();
}

class _StudyPlanPageState extends State<StudyPlanPage> {
  CollectionReference<Map<String, dynamic>> get _plans {
    final uid = widget.profile['user_id']?.toString() ??
        NoctAccountService.auth.currentUser?.uid ?? '';
    return NoctAccountService.db.collection('users').doc(uid).collection('studyPlans');
  }

  Future<void> _openEditor({QueryDocumentSnapshot<Map<String, dynamic>>? existing}) async {
    final titleController = TextEditingController(text: existing?.data()['title']?.toString() ?? '');
    final subjectController = TextEditingController(text: existing?.data()['subject']?.toString() ?? '');
    final notesController = TextEditingController(text: existing?.data()['notes']?.toString() ?? '');
    final durationController = TextEditingController(text: (existing?.data()['durationMinutes'] ?? 45).toString());
    final oldDate = existing?.data()['scheduledAt'];
    DateTime selectedDate = oldDate is Timestamp ? oldDate.toDate() : DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = oldDate is Timestamp
        ? TimeOfDay.fromDateTime(oldDate.toDate())
        : const TimeOfDay(hour: 7, minute: 0);
    bool reminderEnabled = existing?.data()['reminderEnabled'] != false;
    bool? reminderScheduled;
    bool saving = false;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Buat rencana belajar' : 'Ubah rencana belajar'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Nama kegiatan', hintText: 'Contoh: Matematika - Integral')),
                  const SizedBox(height: 10),
                  TextField(controller: subjectController, decoration: const InputDecoration(labelText: 'Mata pelajaran / topik')),
                  const SizedBox(height: 10),
                  TextField(controller: notesController, maxLines: 3, decoration: const InputDecoration(labelText: 'Catatan / target belajar')),
                  const SizedBox(height: 10),
                  TextField(controller: durationController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Durasi (menit)')),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('Jadwal belajar'),
                    subtitle: Text('${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}'),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: () async {
                      final chosen = await showDatePicker(
                        context: dialogContext,
                        initialDate: selectedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (chosen != null) setDialogState(() => selectedDate = DateTime(chosen.year, chosen.month, chosen.day, selectedDate.hour, selectedDate.minute));
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule_rounded),
                    title: const Text('Waktu pengingat'),
                    subtitle: Text(selectedTime.format(dialogContext)),
                    trailing: const Icon(Icons.access_time_rounded),
                    onTap: () async {
                      final chosen = await showTimePicker(
                        context: dialogContext,
                        initialTime: selectedTime,
                      );
                      if (chosen != null) {
                        setDialogState(() => selectedTime = chosen);
                      }
                    },
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: reminderEnabled,
                    onChanged: (value) => setDialogState(() => reminderEnabled = value),
                    title: const Text('Aktifkan pengingat belajar'),
                    subtitle: const Text('Notifikasi lokal di perangkat pada waktu yang dipilih.'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext, false), child: const Text('BATAL')),
            FilledButton(
              onPressed: saving ? null : () async {
                final title = titleController.text.trim();
                final subject = subjectController.text.trim();
                final duration = int.tryParse(durationController.text.trim()) ?? 0;
                if (title.isEmpty || subject.isEmpty || duration < 5 || duration > 720) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lengkapi nama, topik, dan durasi 5–720 menit.')));
                  return;
                }
                setDialogState(() => saving = true);
                try {
                  final scheduledAt = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    selectedDate.day,
                    selectedTime.hour,
                    selectedTime.minute,
                  );
                  final data = <String, dynamic>{
                    'title': title,
                    'subject': subject,
                    'notes': notesController.text.trim(),
                    'scheduledAt': Timestamp.fromDate(scheduledAt),
                    'durationMinutes': duration,
                    'reminderEnabled': reminderEnabled,
                    'completed': existing?.data()['completed'] == true,
                    'updatedAt': FieldValue.serverTimestamp(),
                  };
                  late final String planId;
                  if (existing == null) {
                    data['createdAt'] = FieldValue.serverTimestamp();
                    final created = await _plans.add(data);
                    planId = created.id;
                  } else {
                    await existing.reference.update(data);
                    planId = existing.id;
                  }
                  try {
                    if (reminderEnabled) {
                      reminderScheduled = await ReminderService.schedulePlanReminder(
                        kind: 'study',
                        id: planId,
                        title: 'Waktu belajar: $title',
                        body: '$subject • $duration menit${notesController.text.trim().isEmpty ? '' : ' • ${notesController.text.trim()}'}',
                        scheduledAt: scheduledAt,
                      );
                    } else {
                      await ReminderService.cancelPlanReminder(kind: 'study', id: planId);
                    }
                  } catch (notificationError) {
                    debugPrint('Pengingat belajar belum terjadwal: $notificationError');
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (error) {
                  if (!context.mounted) return;
                  setDialogState(() => saving = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Rencana belum tersimpan: $error')),
                  );
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    subjectController.dispose();
    notesController.dispose();
    durationController.dispose();
    if (result == true && mounted) {
      final message = reminderEnabled && reminderScheduled != true
          ? 'Rencana tersimpan, tetapi pengingat belum dijadwalkan. Periksa izin notifikasi atau gunakan APK Android.'
          : 'Rencana belajar disimpan.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _setCompleted(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
    bool done,
  ) async {
    try {
      await document.reference.update({
        'completed': done,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (done) {
        await ReminderService.cancelPlanReminder(kind: 'study', id: document.id);
      } else {
        final data = document.data();
        final scheduledAt = data['scheduledAt'];
        if (data['reminderEnabled'] != false && scheduledAt is Timestamp) {
          await ReminderService.schedulePlanReminder(
            kind: 'study',
            id: document.id,
            title: 'Waktu belajar: ${data['title'] ?? 'Rencana belajar'}',
            body: '${data['subject'] ?? ''} • ${data['durationMinutes'] ?? 45} menit${(data['notes']?.toString() ?? '').trim().isEmpty ? '' : ' • ${data['notes']}'}',
            scheduledAt: scheduledAt.toDate(),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status rencana gagal diperbarui: $error')),
        );
      }
    }
  }

  Future<void> _delete(QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus rencana belajar?'),
        content: const Text('Rencana ini akan dihapus dari daftar pribadi Anda.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('BATAL')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('HAPUS')),
        ],
      ),
    );
    if (confirmed == true) {
      await ReminderService.cancelPlanReminder(kind: 'study', id: doc.id);
      await doc.reference.delete();
    }
  }

  String _dateLabel(dynamic raw) {
    final date = raw is Timestamp ? raw.toDate() : DateTime.now();
    return '${date.weekdayName}, ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} • ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final user = NoctAccountService.auth.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Sesi akun tidak tersedia. Pilih akun dari halaman Saya.')));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rencana belajar'),
        actions: [IconButton(tooltip: 'Tambah rencana', onPressed: () => _openEditor(), icon: const Icon(Icons.add_rounded))],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _plans.orderBy('scheduledAt').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Rencana belajar tidak dapat dimuat: ${snapshot.error}', textAlign: TextAlign.center)));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.menu_book_outlined, size: 54),
                  const SizedBox(height: 12),
                  const Text('Belum ada rencana belajar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Susun target, jadwal, dan durasi belajar Anda sendiri.', textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  FilledButton.icon(onPressed: () => _openEditor(), icon: const Icon(Icons.add), label: const Text('Buat rencana')),
                ]),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            itemCount: docs.length,
            separatorBuilder: (_, index) => const SizedBox(height: 9),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final completed = data['completed'] == true;
              return Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Checkbox(value: completed, onChanged: (value) => _setCompleted(doc, value == true)),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(data['title']?.toString() ?? 'Rencana belajar', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, decoration: completed ? TextDecoration.lineThrough : null)),
                        const SizedBox(height: 3),
                        Text(data['subject']?.toString() ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                        if ((data['notes']?.toString() ?? '').isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(data['notes'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, height: 1.25)),
                        ],
                        const SizedBox(height: 5),
                        Text('${_dateLabel(data['scheduledAt'])} • ${data['durationMinutes'] ?? 45} menit${data['reminderEnabled'] == false ? ' • tanpa pengingat' : ' • pengingat aktif'}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 10.5)),
                      ]),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _openEditor(existing: doc);
                        if (value == 'delete') _delete(doc);
                      },
                      itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Ubah')), PopupMenuItem(value: 'delete', child: Text('Hapus'))],
                    ),
                  ]),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _openEditor(), child: const Icon(Icons.add_rounded)),
    );
  }
}

extension on DateTime {
  String get weekdayName => const ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'][weekday - 1];
}
