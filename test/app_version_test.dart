import 'package:flutter_test/flutter_test.dart';
import 'package:noct/app_version.dart';

void main() {
  group('AppVersion.matchesRemote', () {
    test('menerima versi dan build NOCT yang sama persis', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.4',
          latestBuildNumber: 44,
        ),
        isTrue,
      );
    });

    test('menolak versi aplikasi sebelumnya', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.3',
          latestBuildNumber: 43,
        ),
        isFalse,
      );
    });

    test('menolak build number yang lebih rendah', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.4',
          latestBuildNumber: 43,
        ),
        isFalse,
      );
    });

    test('menolak build number yang lebih tinggi walaupun versi sama', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.4',
          latestBuildNumber: 45,
        ),
        isFalse,
      );
    });

    test('menolak versi yang berbeda walaupun build number sama', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.5',
          latestBuildNumber: 44,
        ),
        isFalse,
      );
    });
  });
}
