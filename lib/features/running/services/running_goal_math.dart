import 'dart:math' as math;

/// Perhitungan target lari lokal. Angka estimasi selalu ditandai sebagai estimasi.
class RunningGoalMath {
  const RunningGoalMath._();

  static int? targetPaceSecondsPerKm({
    required int targetDistanceMeters,
    required int targetDurationSeconds,
  }) {
    if (targetDistanceMeters <= 0 || targetDurationSeconds <= 0) return null;
    return (targetDurationSeconds * 1000 / targetDistanceMeters).round();
  }

  static double? targetSpeedKmh({
    required int targetDistanceMeters,
    required int targetDurationSeconds,
  }) {
    if (targetDistanceMeters <= 0 || targetDurationSeconds <= 0) return null;
    return targetDistanceMeters / targetDurationSeconds * 3.6;
  }

  static double progressPercent({
    required int currentMeters,
    required int targetMeters,
  }) {
    if (currentMeters <= 0 || targetMeters <= 0) return 0;
    return (currentMeters / targetMeters).clamp(0.0, 1.0).toDouble();
  }

  /// Estimasi ekuivalen jarak 12 menit dari satu sesi 10–30 menit.
  /// Menggunakan relasi durasi-jarak Riegel (eksponen 1,06), tetapi tetap
  /// perkiraan kasar: sesi latihan tidak setara dengan tes 12 menit terukur.
  /// Tidak digunakan untuk memprediksi VO2max atau memberi zona denyut jantung.
  static int? estimate12MinuteDistance({
    required int distanceMeters,
    required int elapsedSeconds,
  }) {
    if (distanceMeters <= 0 || elapsedSeconds < 600 || elapsedSeconds > 1800) {
      return null;
    }
    final speedKmh = distanceMeters / elapsedSeconds * 3.6;
    if (!speedKmh.isFinite || speedKmh < 4 || speedKmh > 24) return null;
    final equivalent = distanceMeters *
        _pow(720 / elapsedSeconds, 1 / 1.06);
    if (!equivalent.isFinite || equivalent <= 0) return null;
    return equivalent.round();
  }

  static double _pow(double base, double exponent) {
    // exp/log avoids adding a dependency for a single local calculation.
    return _exp(_log(base) * exponent);
  }

  static double _log(double value) => math.log(value);
  static double _exp(double value) => math.exp(value);
}
