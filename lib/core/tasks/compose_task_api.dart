import 'package:docker_copilot_app/controller/dc_service.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';

abstract class ComposeTaskApi {
  Future<DcComposeHistoryData> getComposeHistory();

  Future<DcComposeJobData> getComposeJob(String jobId);

  Future<DcComposeDeployData> deployCompose(String filename, String action);
}

class DcServiceComposeTaskApi implements ComposeTaskApi {
  DcServiceComposeTaskApi(this._service);

  final DcService _service;

  @override
  Future<DcComposeHistoryData> getComposeHistory() {
    return _service.getComposeHistory();
  }

  @override
  Future<DcComposeJobData> getComposeJob(String jobId) {
    return _service.getComposeJob(jobId);
  }

  @override
  Future<DcComposeDeployData> deployCompose(String filename, String action) {
    return _service.deployCompose(filename, action);
  }
}
