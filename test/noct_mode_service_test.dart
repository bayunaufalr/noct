import 'package:flutter_test/flutter_test.dart';
import 'package:noct/services/noct_mode_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    NoctModeController.mode.value = NoctAppMode.learning;
  });

  test('mode awal adalah Belajar', () {
    expect(NoctModeController.mode.value, NoctAppMode.learning);
  });

  test('mode Olahraga tersimpan di perangkat', () async {
    await NoctModeController.setMode(NoctAppMode.sport);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('noct.active_mode.v1'), 'sport');
    expect(NoctModeController.mode.value, NoctAppMode.sport);
  });

  test('mode Olahraga dipulihkan setelah inisialisasi ulang', () async {
    SharedPreferences.setMockInitialValues({
      'noct.active_mode.v1': 'sport',
    });

    await NoctModeController.initialize();

    expect(NoctModeController.mode.value, NoctAppMode.sport);
  });

  test('mode selain Olahraga kembali ke Belajar', () async {
    SharedPreferences.setMockInitialValues({
      'noct.active_mode.v1': 'unknown',
    });

    await NoctModeController.initialize();

    expect(NoctModeController.mode.value, NoctAppMode.learning);
  });
}
