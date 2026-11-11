import 'package:docker_copilot_app/model/json_value.dart';

class DcContainerStatsModel {
  const DcContainerStatsModel({
    required this.id,
    required this.name,
    required this.state,
    required this.cpuPercent,
    required this.memoryUsage,
    required this.memoryLimit,
    required this.memoryPercent,
    required this.netRx,
    required this.netTx,
    required this.netRxRate,
    required this.netTxRate,
    required this.blockRead,
    required this.blockWrite,
    required this.pids,
  });

  final String id;
  final String name;
  final String state;
  final double cpuPercent;
  final int memoryUsage;
  final int memoryLimit;
  final double memoryPercent;
  final int netRx;
  final int netTx;
  final double netRxRate;
  final double netTxRate;
  final int blockRead;
  final int blockWrite;
  final int pids;

  double get clampedMemoryPercent => memoryPercent.clamp(0, 100).toDouble();

  factory DcContainerStatsModel.fromJson(Map<String, dynamic> json) {
    return DcContainerStatsModel(
      id: jsonString(json['id']),
      name: jsonString(json['name']),
      state: jsonString(json['state']),
      cpuPercent: jsonDouble(json['cpuPercent']),
      memoryUsage: jsonInt(json['memoryUsage']),
      memoryLimit: jsonInt(json['memoryLimit']),
      memoryPercent: jsonDouble(json['memoryPercent']),
      netRx: jsonInt(json['netRx']),
      netTx: jsonInt(json['netTx']),
      netRxRate: jsonDouble(json['netRxRate']),
      netTxRate: jsonDouble(json['netTxRate']),
      blockRead: jsonInt(json['blockRead']),
      blockWrite: jsonInt(json['blockWrite']),
      pids: jsonInt(json['pids']),
    );
  }
}

class DcContainerLogsModel {
  const DcContainerLogsModel({
    required this.id,
    required this.logs,
    required this.lineCount,
    required this.timestamps,
  });

  final String id;
  final String logs;
  final int lineCount;
  final bool timestamps;

  factory DcContainerLogsModel.fromJson(Map<String, dynamic> json) {
    return DcContainerLogsModel(
      id: jsonString(json['id']),
      logs: jsonString(json['logs']),
      lineCount: jsonInt(json['lineCount']),
      timestamps: jsonBool(json['timestamps']),
    );
  }
}

class DcContainerUpdateRecordModel {
  const DcContainerUpdateRecordModel({
    required this.id,
    required this.containerName,
    required this.originalImage,
    required this.imageNameAndTag,
    required this.phase,
    required this.status,
    required this.error,
    required this.canCancel,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String containerName;
  final String originalImage;
  final String imageNameAndTag;
  final String phase;
  final String status;
  final String error;
  final bool canCancel;
  final String createdAt;
  final String updatedAt;

  bool get isRunning => status == 'running';

  factory DcContainerUpdateRecordModel.fromJson(Map<String, dynamic> json) {
    return DcContainerUpdateRecordModel(
      id: jsonString(json['id']),
      containerName: jsonString(json['containerName']),
      originalImage: jsonString(json['originalImage']),
      imageNameAndTag: jsonString(json['imageNameAndTag']),
      phase: jsonString(json['phase']),
      status: jsonString(json['status']),
      error: jsonString(json['error']),
      canCancel: jsonBool(json['canCancel']),
      createdAt: jsonString(json['createdAt']),
      updatedAt: jsonString(json['updatedAt']),
    );
  }
}
