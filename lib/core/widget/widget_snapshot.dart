class WidgetSnapshot {
  const WidgetSnapshot({
    required this.serverName,
    required this.serverVersion,
    required this.containerCount,
    required this.runningCount,
    required this.updateCount,
    required this.imageCount,
    required this.backupCount,
    required this.updateContainers,
    required this.watchedContainers,
    required this.updatedAt,
    required this.isReachable,
    this.lastSuccessfulAt,
    this.errorMessage,
  });

  final String serverName;
  final String serverVersion;
  final int containerCount;
  final int runningCount;
  final int updateCount;
  final int imageCount;
  final int backupCount;
  final List<Map<String, String>> updateContainers;
  final List<Map<String, Object>> watchedContainers;
  final int updatedAt;
  final int? lastSuccessfulAt;
  final bool isReachable;
  final String? errorMessage;

  Map<String, Object?> toJson() {
    return {
      'serverName': serverName,
      'serverVersion': serverVersion,
      'containerCount': containerCount,
      'runningCount': runningCount,
      'updateCount': updateCount,
      'imageCount': imageCount,
      'backupCount': backupCount,
      'updateContainers': updateContainers,
      'watchedContainers': watchedContainers,
      'updatedAt': updatedAt,
      'lastSuccessfulAt': lastSuccessfulAt,
      'isReachable': isReachable,
      'errorMessage': errorMessage,
    };
  }
}
