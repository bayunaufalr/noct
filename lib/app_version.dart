/// Versi yang tertanam di dalam aplikasi NOCT.
/// Selaraskan dengan pubspec.yaml dan Firestore appConfig/noctVersion.
class AppVersion {
  AppVersion._();

  static const String versionName = '2.4.7';
  static const int buildNumber = 47;

  static bool matchesRemote({
    required String latestVersion,
    required int latestBuildNumber,
  }) {
    return versionName == latestVersion && buildNumber == latestBuildNumber;
  }
}
