import 'package:flutter_test/flutter_test.dart';
import 'package:noct/app_version.dart';

void main() {
  group('AppVersion.matchesRemote', () {
    test('menerima versi dan build NOCT yang sama persis', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.13',
          latestBuildNumber: 53,
        ),
        isTrue,
      );
    });

    test('menolak versi aplikasi sebelumnya', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.6',
          latestBuildNumber: 46,
        ),
        isFalse,
      );
    });

    test('menolak build number yang lebih rendah', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.5',
          latestBuildNumber: 45,
        ),
        isFalse,
      );
    });

    test('menolak build number yang lebih tinggi walaupun versi sama', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.13',
          latestBuildNumber: 54,
        ),
        isFalse,
      );
    });

    test('menolak versi yang berbeda walaupun build number sama', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.6',
          latestBuildNumber: 53,
        ),
        isFalse,
      );
    });
  });
}
