import 'package:flutter/material.dart';

import 'student_login_page.dart';

/// Kompatibilitas route lama. NOCT tidak lagi meminta kode sekolah saat login.
class SchoolEntryPage extends StatelessWidget {
  const SchoolEntryPage({super.key});

  @override
  Widget build(BuildContext context) => const StudentLoginPage();
}
