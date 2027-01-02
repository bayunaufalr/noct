import 'package:flutter_test/flutter_test.dart';
import 'package:noct/features/running/services/running_goal_math.dart';

void main() {
  group('RunningGoalMath', () {
    test('menghitung pace target 3 km dalam 12 menit', () {
      expect(
        RunningGoalMath.targetPaceSecondsPerKm(
          targetDistanceMeters: 3000,
          targetDurationSeconds: 720,
        ),
        240,
      );
    });

    test('menghitung kecepatan target 3 km dalam 12 menit', () {
      expect(
        RunningGoalMath.targetSpeedKmh(
          targetDistanceMeters: 3000,
          targetDurationSeconds: 720,
        ),
        closeTo(15, 0.001),
      );
    });

    test('membatasi progres pada 100 persen', () {
      expect(
        RunningGoalMath.progressPercent(currentMeters: 3600, targetMeters: 3000),
        1,
      );
    });

    test('menolak estimasi dari sesi terlalu singkat', () {
      expect(
        RunningGoalMath.estimate12MinuteDistance(
          distanceMeters: 1000,
          elapsedSeconds: 300,
        ),
        isNull,
      );
    });

    test('mengestimasi ekuivalen 12 menit dari sesi 15 menit', () {
      expect(
        RunningGoalMath.estimate12MinuteDistance(
          distanceMeters: 2400,
          elapsedSeconds: 900,
        ),
        1944,
      );
    });
  });
}
