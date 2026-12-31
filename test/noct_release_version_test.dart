import 'package:flutter_test/flutter_test.dart';
import 'package:noct/app_version.dart';
import 'package:noct/services/app_version_service.dart';

void main() {
  group('Identitas versi NOCT 2.4.7+47', () {
    test('versi aplikasi sesuai rilis yang disiapkan', () {
      expect(AppVersion.versionName, '2.4.7');
      expect(AppVersion.buildNumber, 47);
    });

    test('version gate membaca dokumen NOCT, bukan dokumen CBT', () {
      expect(AppVersionService.configDocumentId, 'noctVersion');
    });

    test('versi remote yang sama diterima', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.7',
          latestBuildNumber: 47,
        ),
        isTrue,
      );
    });

    test('versi remote berbeda ditolak', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.6',
          latestBuildNumber: 46,
        ),
        isFalse,
      );
    });
  });
}
