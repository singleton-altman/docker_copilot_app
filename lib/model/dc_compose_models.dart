import 'package:docker_copilot_app/model/json_value.dart';

class DcComposeFileInfo {
  const DcComposeFileInfo({
    required this.name,
    required this.size,
    required this.updatedAt,
    required this.isEnv,
  });

  final String name;
  final int size;
  final String updatedAt;
  final bool isEnv;

  factory DcComposeFileInfo.fromJson(Map<String, dynamic> json) {
    return DcComposeFileInfo(
      name: jsonString(json['name']),
      size: jsonInt(json['size']),
      updatedAt: jsonString(json['updatedAt']),
      isEnv: jsonBool(json['isEnv']),
    );
  }
}

class DcComposeFilesData {
  const DcComposeFilesData({required this.dir, required this.files});

  final String dir;
  final List<DcComposeFileInfo> files;

  factory DcComposeFilesData.fromJson(Map<String, dynamic> json) {
    return DcComposeFilesData(
      dir: jsonString(json['dir']),
      files: jsonMapList(json['files'])
          .map(DcComposeFileInfo.fromJson)
          .toList(growable: false),
    );
  }
}

class DcComposeFileData {
  const DcComposeFileData({required this.filename, required this.content});

  final String filename;
  final String content;

  factory DcComposeFileData.fromJson(Map<String, dynamic> json) {
    return DcComposeFileData(
      filename: jsonString(json['filename']),
      content: jsonString(json['content']),
    );
  }
}

class DcComposeVersion {
  const DcComposeVersion({
    required this.filename,
    required this.size,
    required this.createdAt,
    required this.action,
    required this.backupName,
  });

  final String filename;
  final int size;
  final String createdAt;
  final String action;
  final String backupName;

  bool get canRollback => backupName.isNotEmpty;

  factory DcComposeVersion.fromJson(Map<String, dynamic> json) {
    return DcComposeVersion(
      filename: jsonString(json['filename']),
      size: jsonInt(json['size']),
      createdAt: jsonString(json['createdAt']),
      action: jsonString(json['action']),
      backupName: jsonString(json['backupName']),
    );
  }
}

class DcComposeVersionsData {
  const DcComposeVersionsData({required this.versions});

  final List<DcComposeVersion> versions;

  factory DcComposeVersionsData.fromJson(Map<String, dynamic> json) {
    return DcComposeVersionsData(
      versions: jsonMapList(json['versions'])
          .map(DcComposeVersion.fromJson)
          .toList(growable: false),
    );
  }
}

class DcComposeTrashItem {
  const DcComposeTrashItem({
    required this.name,
    required this.deletedAt,
    required this.original,
  });

  final String name;
  final String deletedAt;
  final String original;

  factory DcComposeTrashItem.fromJson(Map<String, dynamic> json) {
    return DcComposeTrashItem(
      name: jsonString(json['name']),
      deletedAt: jsonString(json['deletedAt']),
      original: jsonString(json['original']),
    );
  }
}

class DcComposeTrashData {
  const DcComposeTrashData({required this.items});

  final List<DcComposeTrashItem> items;

  factory DcComposeTrashData.fromJson(Map<String, dynamic> json) {
    return DcComposeTrashData(
      items: jsonMapList(json['items'])
          .map(DcComposeTrashItem.fromJson)
          .toList(growable: false),
    );
  }
}

class DcComposeJobStep {
  const DcComposeJobStep({
    required this.stage,
    required this.status,
    required this.message,
  });

  final String stage;
  final String status;
  final String message;

  factory DcComposeJobStep.fromJson(Map<String, dynamic> json) {
    return DcComposeJobStep(
      stage: jsonString(json['stage']),
      status: jsonString(json['status']),
      message: jsonString(json['message']),
    );
  }
}

class DcComposeServiceState {
  const DcComposeServiceState({
    required this.name,
    required this.state,
    required this.health,
  });

  final String name;
  final String state;
  final String health;

  bool get isHealthy => health == 'healthy';
  bool get isUnhealthy => health == 'unhealthy';

  factory DcComposeServiceState.fromJson(Map<String, dynamic> json) {
    return DcComposeServiceState(
      name: jsonString(json['name']),
      state: jsonString(json['state']),
      health: jsonString(json['health']),
    );
  }
}

class DcComposeJobResult {
  const DcComposeJobResult({
    required this.id,
    required this.filename,
    required this.action,
    required this.success,
    required this.output,
    required this.steps,
    required this.finishedAt,
    required this.createdAt,
    required this.startedAt,
    required this.status,
    required this.configSha256,
    required this.services,
  });

  final String id;
  final String filename;
  final String action;
  final bool success;
  final String output;
  final List<DcComposeJobStep> steps;
  final String finishedAt;
  final String createdAt;
  final String startedAt;
  final String status;
  final String configSha256;
  final List<DcComposeServiceState> services;

  factory DcComposeJobResult.fromJson(Map<String, dynamic> json) {
    return DcComposeJobResult(
      id: jsonString(json['id']),
      filename: jsonString(json['filename']),
      action: jsonString(json['action']),
      success: jsonBool(json['success']),
      output: jsonString(json['output']),
      steps: jsonMapList(json['steps'])
          .map(DcComposeJobStep.fromJson)
          .toList(growable: false),
      finishedAt: jsonString(json['finishedAt']),
      createdAt: jsonString(json['createdAt']),
      startedAt: jsonString(json['startedAt']),
      status: jsonString(json['status']),
      configSha256: jsonString(json['configSha256']),
      services: jsonMapList(json['services'])
          .map(DcComposeServiceState.fromJson)
          .toList(growable: false),
    );
  }
}

class DcComposeJob {
  const DcComposeJob({
    required this.id,
    required this.filename,
    required this.action,
    required this.status,
    required this.createdAt,
    required this.startedAt,
    required this.updatedAt,
    required this.result,
    required this.configSha256,
  });

  final String id;
  final String filename;
  final String action;
  final String status;
  final String createdAt;
  final String startedAt;
  final String updatedAt;
  final DcComposeJobResult? result;
  final String configSha256;

  bool get isActive => status == 'queued' || status == 'running';
  bool get isTerminal =>
      status == 'succeeded' || status == 'failed' || status == 'interrupted';

  factory DcComposeJob.fromJson(Map<String, dynamic> json) {
    final rawResult = json['result'];
    return DcComposeJob(
      id: jsonString(json['id']),
      filename: jsonString(json['filename']),
      action: jsonString(json['action']),
      status: jsonString(json['status']),
      createdAt: jsonString(json['createdAt']),
      startedAt: jsonString(json['startedAt']),
      updatedAt: jsonString(json['updatedAt']),
      result: rawResult is Map
          ? DcComposeJobResult.fromJson(Map<String, dynamic>.from(rawResult))
          : null,
      configSha256: jsonString(json['configSha256']),
    );
  }
}

class DcComposeJobData {
  const DcComposeJobData({
    required this.done,
    required this.result,
    required this.status,
    required this.job,
  });

  final bool done;
  final DcComposeJobResult? result;
  final String status;
  final DcComposeJob? job;

  factory DcComposeJobData.fromJson(Map<String, dynamic> json) {
    final rawResult = json['result'];
    final rawJob = json['job'];
    final job = rawJob is Map
        ? DcComposeJob.fromJson(Map<String, dynamic>.from(rawJob))
        : null;
    final result = rawResult is Map
        ? DcComposeJobResult.fromJson(Map<String, dynamic>.from(rawResult))
        : job?.result;
    return DcComposeJobData(
      done: jsonBool(json['done']),
      status: jsonString(json['status']),
      result: result,
      job: job,
    );
  }
}

class DcComposeHistoryData {
  const DcComposeHistoryData({required this.results, required this.jobs});

  final List<DcComposeJobResult> results;
  final List<DcComposeJob> jobs;

  factory DcComposeHistoryData.fromJson(Map<String, dynamic> json) {
    return DcComposeHistoryData(
      results: jsonMapList(json['results'])
          .map(DcComposeJobResult.fromJson)
          .toList(growable: false),
      jobs: jsonMapList(json['jobs'])
          .map(DcComposeJob.fromJson)
          .toList(growable: false),
    );
  }
}

class DcComposeDeployData {
  const DcComposeDeployData({required this.jobID, required this.job});

  final String jobID;
  final DcComposeJob? job;

  factory DcComposeDeployData.fromJson(Map<String, dynamic> json) {
    final rawJob = json['job'];
    return DcComposeDeployData(
      jobID: jsonString(json['jobID']),
      job: rawJob is Map
          ? DcComposeJob.fromJson(Map<String, dynamic>.from(rawJob))
          : null,
    );
  }
}
