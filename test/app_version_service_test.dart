import 'package:flutter_test/flutter_test.dart';
import 'package:noct/services/app_version_service.dart';

void main() {
  test('NOCT memakai dokumen versi terpisah dari Versatile CBT', () {
    expect(AppVersionService.configDocumentId, 'noctVersion');
  });
}
