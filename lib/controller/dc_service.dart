import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/core/diagnostics/redacting_log_interceptor.dart';
import 'package:docker_copilot_app/core/session/server_url.dart';
import 'package:docker_copilot_app/model/dc_auth.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:docker_copilot_app/model/dc_container_list_model.dart';
import 'package:docker_copilot_app/model/dc_container_runtime_models.dart';
import 'package:docker_copilot_app/model/dc_imgae_list_model.dart';
import 'package:docker_copilot_app/model/dc_mcp_model.dart';
import 'package:docker_copilot_app/model/dc_response.dart';
import 'package:docker_copilot_app/model/dc_update_result.dart';
import 'package:docker_copilot_app/model/dc_version_info.dart';
import 'package:docker_copilot_app/model/json_value.dart';
import 'package:docker_copilot_app/utils/dialog_utils.dart';
import 'package:docker_copilot_app/utils/logger.dart';
import 'package:get/get.dart';
import 'package:docker_copilot_app/controller/dc_controller.dart';

enum DcAction {
  login,
  version,
  containers,
  containerUpdate,
  containerRename,
  containerStop,
  containerStart,
  containerRestart,
  containerStats,
  containerLogs,
  containerCancelUpdate,
  containerUpdates,
  imageList,
  imageDelete,
  backup,
  backup2compose,
  backupList,
  restoreBackup,
  deleteBackup,
  progress,
  composeFiles,
  composeFile,
  composeSave,
  composeValidate,
  composeDelete,
  composeVersions,
  composeRollback,
  composeTrash,
  composeRestore,
  composeDeploy,
  composeJob,
  composeHistory,
  mcpConfig,
  mcpConfigSave,
}

class DcService {
  var cookie = '';
  late final Dio _dio;

  DcService({Dio? dio}) {
    _dio = dio ??
        Dio(BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 120),
            sendTimeout: const Duration(seconds: 60)))
      ..interceptors.add(RedactingLogInterceptor())
      ..interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) {
          if (cookie.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $cookie';
          }
          handler.next(options);
        },
      ));
  }

  Future<DcResponse?> coreRequest(String path,
      {String? info,
      String? method,
      Map<String, dynamic>? queryParameters,
      Map<String, dynamic>? data,
      ValidateStatus? validateStatus,
      String? contentType = 'application/json'}) async {
    try {
      final response = await _dio.request(
        path,
        queryParameters: queryParameters,
        data: data,
        options: Options(
            method: method,
            validateStatus: validateStatus,
            contentType: contentType),
      );
      // Check if response.data is null or not the expected format
      if (response.data is Map<String, dynamic>) {
        return DcResponse.fromJson(response.data);
      } else {
        throw const FormatException('Unexpected response format');
      }
    } on DioException catch (e) {
      final error = ApiException.fromDio(e);
      if (error.isUnauthorized) {
        try {
          final controller = Get.find<DcController>();
          controller.clearSession();
        } catch (_) {
          // 测试或未注册控制器的场景不因清理会话而二次失败。
        }
      }
      throw error;
    } on FormatException catch (e) {
      throw ApiException.decode(e);
    } catch (e) {
      log.d('unexpected client error type: ${e.runtimeType}');
      throw const ApiException(
        kind: ApiErrorKind.unknown,
        message: '操作失败，请稍后重试',
      );
    }
  }

  Future<DcResponse?> request(DcAction action,
      {String? info,
      Map<String, dynamic>? queryParameters,
      Map<String, dynamic>? data,
      ValidateStatus? validateStatus,
      String? contentType = 'application/json'}) async {
    final path = _path(action, info);
    final method = _method(action);
    return await coreRequest(
      path,
      method: method,
      queryParameters: queryParameters,
      data: data,
      validateStatus: validateStatus,
      contentType: contentType,
    );
  }

  Future<DcAuth> login(String host, String secureKey) async {
    final baseUrl = normalizeServerHost(host);
    if (baseUrl.isEmpty) {
      throw const ApiException(
        kind: ApiErrorKind.network,
        message: '服务器地址为空或格式无效',
      );
    }
    final url = '$baseUrl/api/';
    _dio.options.baseUrl = url;
    final resp = await request(
      DcAction.login,
      data: {'secretKey': secureKey},
      contentType: 'application/x-www-form-urlencoded',
      validateStatus: (status) => status == 200,
    );
    if (resp?.code != 200 && resp?.code != 201) {
      throw ApiException.business(resp?.code ?? -1, resp?.msg);
    }
    return DcAuth.fromJson(resp?.data);
  }

  Future<DcVersionInfo?> getVersionInfo() async {
    final response = await request(DcAction.version);
    if (response?.code != 200) {
      throw ApiException.business(response?.code ?? -1, response?.msg);
    }
    return DcVersionInfo.fromJson(response?.data);
  }

  Future<List<DcContainerListModel>> getContainerList() async {
    final response = await request(DcAction.containers);
    if (response?.code != 0) {
      throw ApiException.business(response?.code ?? -1, response?.msg);
    }
    return (response?.data as List)
        .map((el) => DcContainerListModel.fromJson(el))
        .toList();
  }

  Future<String> updateContainer(String id, Map<String, dynamic> data) async {
    final resp = await request(
      DcAction.containerUpdate,
      info: id,
      data: data,
      contentType: 'application/x-www-form-urlencoded',
    );
    if (resp?.code != 200) {
      DialogUtils.showErrorSnackbar('提示', '更新失败');
      throw ApiException.business(resp?.code ?? -1, resp?.msg);
    }
    return (resp?.data as Map<String, dynamic>)['taskID'];
  }

  Future<String> renameContainer(String id, String name) async {
    final resp = await request(DcAction.containerRename,
        info: id, queryParameters: {'newName': name});
    if (resp?.code != 200) {
      throw ApiException.business(resp?.code ?? -1, resp?.msg);
    }
    return resp!.msg;
  }

  Future<String> stopContainer(String id) async {
    final resp = await request(DcAction.containerStop, info: id);
    if (resp?.code != 200) {
      throw ApiException.business(resp?.code ?? -1, resp?.msg);
    }
    return resp!.msg;
  }

  Future<String> startContainer(String id) async {
    final resp = await request(DcAction.containerStart, info: id);
    if (resp?.code != 200) {
      throw ApiException.business(resp?.code ?? -1, resp?.msg);
    }
    return resp!.msg;
  }

  Future<String> restartContainer(String id) async {
    final resp = await request(DcAction.containerRestart, info: id);
    if (resp?.code != 200) {
      throw ApiException.business(resp?.code ?? -1, resp?.msg);
    }
    return resp!.msg;
  }

  Future<List?> getBackupList() async {
    final response = await request(DcAction.backupList);
    if (response?.code != 200) {
      throw ApiException.business(response?.code ?? -1, response?.msg);
    }
    return (response?.data);
  }

  Future<String> deleteBackupV1({required String id}) async {
    final response = await request(
      DcAction.deleteBackup,
      info: id,
      validateStatus: (status) => status == 200,
    );
    _ensureSuccess(response);
    return response?.msg ?? '删除成功';
  }

  Future<String> deleteBackupV2({required String filename}) async {
    try {
      final response = await coreRequest(
        'container/backups',
        method: 'DELETE',
        queryParameters: {'filename': filename},
        validateStatus: (status) => status == 200,
      );
      _ensureSuccess(response);
      return response?.msg ?? '删除成功';
    } on ApiException catch (e) {
      if (!e.isUnsupported) rethrow;
      return deleteBackupV1(id: filename);
    }
  }

  Future<String> restoreBackup(String id) async {
    try {
      final response = await coreRequest(
        'container/backups/restore',
        method: 'POST',
        data: {'filename': id},
        validateStatus: (status) => status == 200,
      );
      _ensureSuccess(response);
      return response?.msg ?? '恢复成功';
    } on ApiException catch (e) {
      if (!e.isUnsupported) rethrow;
      final response = await request(
        DcAction.restoreBackup,
        info: id,
        validateStatus: (status) => status == 200,
      );
      _ensureSuccess(response);
      return response?.msg ?? '恢复成功';
    }
  }

  Future<DcResponse?> deleteImage(String id, {bool force = false}) => request(
        DcAction.imageDelete,
        info: id,
        queryParameters: {'force': force ? 'true' : 'false'},
        validateStatus: (status) => status == 200,
      );

  Future<String?> backupContainer() async {
    final resp = await request(
      DcAction.backup,
      validateStatus: (status) => status == 200,
    );
    return resp?.msg;
  }

  Future<String?> backupContainer2compose() async {
    final resp = await request(
      DcAction.backup2compose,
      validateStatus: (status) => status == 200,
    );
    return resp?.msg;
  }

  Future<DcUpdateResult> progress(String id) async {
    final resp = await request(
      DcAction.progress,
      info: id,
      validateStatus: (status) => status == 200,
    );
    if (resp?.code != 200) {
      throw ApiException.business(resp?.code ?? -1, resp?.msg);
    }
    final result = DcUpdateResult.fromJson(resp!.data);
    return result;
  }

  Future<List<DcImgaeListModel>> getImageList() async {
    final response = await request(
      DcAction.imageList,
      validateStatus: (status) => status == 200,
    );
    return (response?.data as List)
        .map((el) => DcImgaeListModel.fromJson(el))
        .toList();
  }

  Future<List<DcContainerStatsModel>> getContainerStats() async {
    final resp = await request(DcAction.containerStats);
    _ensureSuccess(resp, allowZeroCode: true);
    final data = resp?.data;
    if (data is! List) return <DcContainerStatsModel>[];
    return data
        .whereType<Map>()
        .map((item) => DcContainerStatsModel.fromJson(jsonMap(item)))
        .toList();
  }

  Future<DcContainerLogsModel> getContainerLogs(
    String id, {
    int tail = 300,
    bool timestamps = false,
  }) async {
    final resp = await request(
      DcAction.containerLogs,
      info: id,
      queryParameters: {
        'tail': tail.toString(),
        'timestamps': timestamps ? 'true' : 'false',
      },
    );
    _ensureSuccess(resp);
    return DcContainerLogsModel.fromJson(jsonMap(resp?.data));
  }

  Future<String> cancelContainerUpdate(String name) async {
    final resp = await request(DcAction.containerCancelUpdate, info: name);
    _ensureSuccess(resp, allowZeroCode: true);
    return resp?.msg ?? '已请求中断';
  }

  Future<List<DcContainerUpdateRecordModel>> getContainerUpdates() async {
    final resp = await request(DcAction.containerUpdates);
    _ensureSuccess(resp, allowZeroCode: true);
    final data = resp?.data;
    if (data is! List) return <DcContainerUpdateRecordModel>[];
    return data
        .whereType<Map>()
        .map((item) => DcContainerUpdateRecordModel.fromJson(jsonMap(item)))
        .toList();
  }

  Future<DcComposeFilesData> getComposeFiles() async {
    final resp = await request(DcAction.composeFiles);
    _ensureSuccess(resp);
    return DcComposeFilesData.fromJson(jsonMap(resp?.data));
  }

  Future<DcComposeFileData> readComposeFile(String filename) async {
    final resp = await request(
      DcAction.composeFile,
      queryParameters: {'filename': filename},
    );
    _ensureSuccess(resp);
    return DcComposeFileData.fromJson(jsonMap(resp?.data));
  }

  Future<void> saveComposeFile(String filename, String content) async {
    final resp = await request(
      DcAction.composeSave,
      data: {'filename': filename, 'content': content},
    );
    _ensureSuccess(resp);
  }

  Future<void> validateCompose(String filename, String content) async {
    final resp = await request(
      DcAction.composeValidate,
      data: {'filename': filename, 'content': content},
    );
    _ensureSuccess(resp);
  }

  Future<void> deleteComposeFile(String filename) async {
    final resp = await request(
      DcAction.composeDelete,
      queryParameters: {'filename': filename},
    );
    _ensureSuccess(resp);
  }

  Future<DcComposeVersionsData> getComposeVersions(String filename) async {
    final resp = await request(
      DcAction.composeVersions,
      queryParameters: {'filename': filename},
    );
    _ensureSuccess(resp);
    return DcComposeVersionsData.fromJson(jsonMap(resp?.data));
  }

  Future<void> rollbackCompose(String filename, String backupName) async {
    final resp = await request(
      DcAction.composeRollback,
      data: {'filename': filename, 'backupName': backupName},
    );
    _ensureSuccess(resp);
  }

  Future<DcComposeTrashData> getComposeTrash() async {
    final resp = await request(DcAction.composeTrash);
    _ensureSuccess(resp);
    return DcComposeTrashData.fromJson(jsonMap(resp?.data));
  }

  Future<void> restoreCompose(String name) async {
    final resp = await request(
      DcAction.composeRestore,
      data: {'name': name},
    );
    _ensureSuccess(resp);
  }

  Future<DcComposeDeployData> deployCompose(
    String filename,
    String action,
  ) async {
    final resp = await request(
      DcAction.composeDeploy,
      data: {'filename': filename, 'action': action},
    );
    _ensureSuccess(resp);
    return DcComposeDeployData.fromJson(jsonMap(resp?.data));
  }

  Future<DcComposeJobData> getComposeJob(String jobId) async {
    final resp = await request(
      DcAction.composeJob,
      queryParameters: {'jobId': jobId},
    );
    _ensureSuccess(resp);
    return DcComposeJobData.fromJson(jsonMap(resp?.data));
  }

  Future<DcComposeHistoryData> getComposeHistory() async {
    final resp = await request(DcAction.composeHistory);
    _ensureSuccess(resp);
    return DcComposeHistoryData.fromJson(jsonMap(resp?.data));
  }

  Future<DcMcpConfigModel> getMcpConfig() async {
    final resp = await request(DcAction.mcpConfig);
    _ensureSuccess(resp);
    return DcMcpConfigModel.fromJson(jsonMap(resp?.data));
  }

  Future<DcMcpConfigModel> saveMcpConfig({
    required bool enabled,
    String accessKey = '',
  }) async {
    final resp = await request(
      DcAction.mcpConfigSave,
      data: {'enabled': enabled, 'accessKey': accessKey},
    );
    _ensureSuccess(resp);
    return DcMcpConfigModel.fromJson(jsonMap(resp?.data));
  }

  void _ensureSuccess(DcResponse? resp, {bool allowZeroCode = false}) {
    final code = resp?.code;
    if (code == 200 || (allowZeroCode && code == 0)) {
      return;
    }
    throw ApiException.business(code ?? -1, resp?.msg);
  }

  @visibleForTesting
  ({String path, String method}) debugResolve(
    DcAction action, {
    String? info,
  }) {
    return (path: _path(action, info), method: _method(action));
  }

  _path(DcAction action, String? extra) {
    switch (action) {
      case DcAction.login:
        return 'auth';
      case DcAction.version:
        return 'version?type=local';
      case DcAction.containers:
        return 'containers';
      case DcAction.containerRename:
        return 'container/$extra/rename';
      case DcAction.containerUpdate:
        return 'container/$extra/update';
      case DcAction.containerRestart:
        return 'container/$extra/restart';
      case DcAction.containerStart:
        return 'container/$extra/start';
      case DcAction.containerStop:
        return 'container/$extra/stop';
      case DcAction.containerStats:
        return 'container/stats';
      case DcAction.containerLogs:
        return 'container/$extra/logs';
      case DcAction.containerCancelUpdate:
        return 'container/$extra/update/cancel';
      case DcAction.containerUpdates:
        return 'container/updates';
      case DcAction.imageList:
        return 'images';
      case DcAction.imageDelete:
        return 'image/$extra';
      case DcAction.backup:
        return 'container/backup';
      case DcAction.backupList:
        return 'container/listBackups';
      case DcAction.restoreBackup:
        return 'container/backups/$extra/restore';
      case DcAction.deleteBackup:
        return 'container/backups/$extra';
      case DcAction.progress:
        return 'progress/$extra';
      case DcAction.backup2compose:
        return 'container/backup2compose';
      case DcAction.composeFiles:
        return 'compose/files';
      case DcAction.composeFile:
      case DcAction.composeSave:
      case DcAction.composeDelete:
        return 'compose/file';
      case DcAction.composeValidate:
        return 'compose/validate';
      case DcAction.composeVersions:
        return 'compose/versions';
      case DcAction.composeRollback:
        return 'compose/rollback';
      case DcAction.composeTrash:
        return 'compose/trash';
      case DcAction.composeRestore:
        return 'compose/restore';
      case DcAction.composeDeploy:
        return 'compose/deploy';
      case DcAction.composeJob:
        return 'compose/job';
      case DcAction.composeHistory:
        return 'compose/history';
      case DcAction.mcpConfig:
      case DcAction.mcpConfigSave:
        return 'mcp/config';
    }
  }

  _method(DcAction action) {
    switch (action) {
      case DcAction.login:
      case DcAction.containerRename:
      case DcAction.containerUpdate:
      case DcAction.restoreBackup:
      case DcAction.containerRestart:
      case DcAction.containerStart:
      case DcAction.containerStop:
      case DcAction.containerCancelUpdate:
      case DcAction.composeValidate:
      case DcAction.composeRollback:
      case DcAction.composeRestore:
      case DcAction.composeDeploy:
      case DcAction.mcpConfigSave:
        return 'POST';
      case DcAction.composeSave:
        return 'PUT';
      case DcAction.version:
      case DcAction.containers:
      case DcAction.containerStats:
      case DcAction.containerLogs:
      case DcAction.containerUpdates:
      case DcAction.imageList:
      case DcAction.backupList:
      case DcAction.backup:
      case DcAction.backup2compose:
      case DcAction.progress:
      case DcAction.composeFiles:
      case DcAction.composeFile:
      case DcAction.composeVersions:
      case DcAction.composeTrash:
      case DcAction.composeJob:
      case DcAction.composeHistory:
      case DcAction.mcpConfig:
        return 'GET';
      case DcAction.deleteBackup:
      case DcAction.imageDelete:
      case DcAction.composeDelete:
        return 'DELETE';
    }
  }
}
