/// Defines the deployment and runtime environment for Money Manager V2.
enum EnvironmentType {
  dev,
  qa,
  stage,
  prod,
}

/// Central configuration for security, environment boundaries, and AI governance.
class AppEnvironment {
  const AppEnvironment._({
    required this.environmentType,
    required this.appName,
    required this.applicationId,
    required this.enableVerboseLogs,
    required this.allowMockData,
    required this.enforceStrictSecurity,
    required this.enableAiCloudFeatures,
    required this.requireExplicitAiConsent,
    required this.databaseName,
  });

  final EnvironmentType environmentType;
  final String appName;
  final String applicationId;
  final bool enableVerboseLogs;
  final bool allowMockData;
  final bool enforceStrictSecurity;
  final bool enableAiCloudFeatures;
  final bool requireExplicitAiConsent;
  final String databaseName;

  static AppEnvironment _current = AppEnvironment.dev();

  static AppEnvironment get current => _current;

  static set current(AppEnvironment env) {
    _current = env;
  }

  /// Development Environment (local testing, mock services allowed, debug logging)
  factory AppEnvironment.dev() {
    return const AppEnvironment._(
      environmentType: EnvironmentType.dev,
      appName: 'Money Manager Dev',
      applicationId: 'com.saisurya.money_manager.dev',
      enableVerboseLogs: true,
      allowMockData: true,
      enforceStrictSecurity: false,
      enableAiCloudFeatures: true,
      requireExplicitAiConsent: true,
      databaseName: 'money_manager_dev.db',
    );
  }

  /// QA Environment (automated UI tests, integration runs, sanitized fixtures)
  factory AppEnvironment.qa() {
    return const AppEnvironment._(
      environmentType: EnvironmentType.qa,
      appName: 'Money Manager QA',
      applicationId: 'com.saisurya.money_manager.qa',
      enableVerboseLogs: true,
      allowMockData: true,
      enforceStrictSecurity: true,
      enableAiCloudFeatures: false, // Pure deterministic offline testing in QA
      requireExplicitAiConsent: true,
      databaseName: 'money_manager_qa.db',
    );
  }

  /// Staging Environment (Pre-production release candidate, production-like data, no debug bypasses)
  factory AppEnvironment.stage() {
    return const AppEnvironment._(
      environmentType: EnvironmentType.stage,
      appName: 'Money Manager Stage',
      applicationId: 'com.saisurya.money_manager.stage',
      enableVerboseLogs: false,
      allowMockData: false,
      enforceStrictSecurity: true,
      enableAiCloudFeatures: true,
      requireExplicitAiConsent: true,
      databaseName: 'money_manager_stage.db',
    );
  }

  /// Production Environment (Hardened, zero sensitive logs, strict encryption, explicit AI opt-in)
  factory AppEnvironment.prod() {
    return const AppEnvironment._(
      environmentType: EnvironmentType.prod,
      appName: 'Money Manager',
      applicationId: 'com.saisurya.money_manager',
      enableVerboseLogs: false,
      allowMockData: false,
      enforceStrictSecurity: true,
      enableAiCloudFeatures: true,
      requireExplicitAiConsent: true, // Non-negotiable in production
      databaseName: 'money_manager_prod.db',
    );
  }

  bool get isDev => environmentType == EnvironmentType.dev;
  bool get isQa => environmentType == EnvironmentType.qa;
  bool get isStage => environmentType == EnvironmentType.stage;
  bool get isProd => environmentType == EnvironmentType.prod;
}
