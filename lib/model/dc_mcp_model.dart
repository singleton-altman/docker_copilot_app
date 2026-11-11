import 'package:docker_copilot_app/model/json_value.dart';

class DcMcpConfigModel {
  const DcMcpConfigModel({
    required this.enabled,
    required this.accessKey,
    required this.endpoint,
  });

  final bool enabled;
  final String accessKey;
  final String endpoint;

  bool get hasAccessKey => accessKey.isNotEmpty;

  factory DcMcpConfigModel.fromJson(Map<String, dynamic> json) {
    return DcMcpConfigModel(
      enabled: jsonBool(json['enabled']),
      accessKey: jsonString(json['accessKey']),
      endpoint: jsonString(json['endpoint']),
    );
  }
}
