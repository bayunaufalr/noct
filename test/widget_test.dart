import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:noct/app_branding.dart';
import 'package:noct/screens/student_login_page.dart';

void main() {
  testWidgets(
    'Login NOCT hanya meminta email dan password tanpa kode sekolah',
    (tester) async {
      // Gunakan ukuran layar tetap agar tata letak pengujian konsisten.
      tester.view.physicalSize = const Size(1080, 2160);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: StudentLoginPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StudentLoginPage), findsOneWidget);
      expect(find.text(AppBranding.appName), findsOneWidget);
      expect(find.text('Alamat e-mail'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Kode Sekolah'), findsNothing);

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields, hasLength(2));

      // Field pertama hanya untuk alamat email.
      expect(fields[0].decoration?.hintText, 'nama@email.com');
      expect(fields[0].keyboardType, TextInputType.emailAddress);
      expect(fields[0].autocorrect, isFalse);

      // Field kedua untuk password.
      expect(fields[1].decoration?.hintText, 'Masukkan password');
      expect(fields[1].obscureText, isTrue);
    },
  );
}
