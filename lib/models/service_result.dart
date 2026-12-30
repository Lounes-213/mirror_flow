/// Typed error codes returned by [ScrcpyService] so the UI can show
/// calm, localized, actionable guidance instead of raw stack traces.
enum ServiceErrorCode {
  scrcpyNotFound,
  adbNotFound,
  invalidPath,
  invalidIp,
  invalidPort,
  invalidPairingCode,
  invalidApk,
  noDeviceSelected,
  deviceUnauthorized,
  deviceOffline,
  timeout,
  pairingFailed,
  connectFailed,
  installFailed,
  processFailed,
  cancelled,
}

/// Result wrapper that avoids silent failures and raw uncaught exceptions.
class ServiceResult<T> {
  final bool isSuccess;
  final T? data;
  final ServiceErrorCode? errorCode;
  final String? detail;

  const ServiceResult._({
    required this.isSuccess,
    this.data,
    this.errorCode,
    this.detail,
  });

  factory ServiceResult.ok([T? data]) =>
      ServiceResult._(isSuccess: true, data: data);

  factory ServiceResult.fail(ServiceErrorCode code, [String? detail]) =>
      ServiceResult._(isSuccess: false, errorCode: code, detail: detail);
}

/// Snapshot of local tooling health shown in Simple Mode and Library settings.
class EnvironmentHealth {
  final bool scrcpyFound;
  final bool adbFound;
  final String scrcpyPath;
  final String adbPath;
  final String? scrcpyVersion;
  final bool isWaylandSession;

  const EnvironmentHealth({
    required this.scrcpyFound,
    required this.adbFound,
    required this.scrcpyPath,
    required this.adbPath,
    this.scrcpyVersion,
    this.isWaylandSession = false,
  });

  bool get isReady => scrcpyFound && adbFound;
}
