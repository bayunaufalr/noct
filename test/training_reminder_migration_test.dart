import 'package:flutter_test/flutter_test.dart';
import 'package:noct/features/reminders/reminder_service.dart';

void main() {
  group('TrainingReminder legacy category migration', () {
    test('does not relabel strength reminders as running', () {
      final reminder = TrainingReminder.fromJson({
        'id': 1,
        'activity': 'strength-training',
        'weekdays': [1, 3, 5],
        'hour': 7,
        'minute': 0,
        'durationMinutes': 30,
      });
      expect(reminder.activity, 'Latihan otot / kekuatan');
    });

    test('keeps running reminders unchanged', () {
      final reminder = TrainingReminder.fromJson({
        'id': 2,
        'activity': 'Lari',
        'weekdays': [2, 4, 6],
      });
      expect(reminder.activity, 'Lari');
    });
  });
}
