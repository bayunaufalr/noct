import 'package:flutter_test/flutter_test.dart';
import 'package:noct/app_version.dart';
import 'package:noct/services/app_version_service.dart';

void main() {
  group('Identitas versi NOCT 2.4.13+53', () {
    test('versi aplikasi sesuai rilis yang disiapkan', () {
      expect(AppVersion.versionName, '2.4.13');
      expect(AppVersion.buildNumber, 53);
    });

    test('version gate membaca dokumen NOCT, bukan dokumen CBT', () {
      expect(AppVersionService.configDocumentId, 'noctVersion');
    });

    test('versi remote yang sama diterima', () {
      expect(
        AppVersion.matchesRemote(
          latestVersion: '2.4.13',
          latestBuildNumber: 53,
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
