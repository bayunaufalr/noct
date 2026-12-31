/// Versi yang tertanam di dalam aplikasi NOCT.
///
/// Setiap rilis wajib menyelaraskan nilai ini dengan `version:` di
/// `pubspec.yaml` dan dokumen Firestore `appConfig/noctVersion`.
class AppVersion {
  AppVersion._();

  static const String versionName = '2.4.4';
  static const int buildNumber = 44;

  static bool matchesRemote({
    required String latestVersion,
    required int latestBuildNumber,
  }) {
    return versionName == latestVersion && buildNumber == latestBuildNumber;
  }
}
