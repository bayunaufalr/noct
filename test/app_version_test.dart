import 'package:flutter_test/flutter_test.dart';

import 'package:noct/app_version.dart';

void main() {
  group('AppVersion.matchesRemote', () {
    test('menerima versi dan build NOCT yang sama persis', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.1',
          latestBuildNumber: 41,
        ),
        isTrue,
      );
    });

    test('menolak versi aplikasi sebelumnya', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.0',
          latestBuildNumber: 40,
        ),
        isFalse,
      );
    });

    test('menolak build number yang lebih rendah', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.1',
          latestBuildNumber: 40,
        ),
        isFalse,
      );
    });

    test('menolak build number yang berbeda walaupun versi sama', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.1',
          latestBuildNumber: 42,
        ),
        isFalse,
      );
    });

    test('menolak versi yang berbeda walaupun build number sama', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.2',
          latestBuildNumber: 41,
        ),
        isFalse,
      );
    });
  });
}
