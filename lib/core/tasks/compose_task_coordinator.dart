import 'package:docker_copilot_app/core/api/api_error.dart';
import 'package:docker_copilot_app/core/tasks/compose_task_api.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:get/get.dart';

class ComposeSubmissionException implements Exception {
  const ComposeSubmissionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 服务器级 Compose 任务观察器。
///
/// 页面只负责触发刷新和展示；任务真相由服务端 history/job 决定。
/// 提交失败不能推断服务端未接收，因此进入 submission_unknown 并禁止自动重发。
class ComposeTaskCoordinator extends GetxController {
  ComposeTaskCoordinator(this._api, {this.onTerminal});

  final ComposeTaskApi _api;
  final void Function(DcComposeJob job)? onTerminal;

  final jobs = <DcComposeJob>[].obs;
  final historyUnavailable = false.obs;
  final isRefreshing = false.obs;
  final hasLoadedHistory = false.obs;

  final Map<String, DcComposeJob> _localJobs = {};

  void reset() {
    jobs.clear();
    _localJobs.clear();
    historyUnavailable.value = false;
    isRefreshing.value = false;
    hasLoadedHistory.value = false;
  }

  List<DcComposeJob> jobsFor(String filename) {
    return jobs.where((job) => job.filename == filename).toList();
  }

  DcComposeJob? latestJobFor(
    String filename, {
    bool requireFingerprint = false,
  }) {
    for (final job in jobs) {
      if (job.filename != filename) continue;
      if (requireFingerprint && job.configSha256.isEmpty) continue;
      return job;
    }
    return null;
  }

  bool blocksSubmission(String filename) {
    return jobs.any((job) {
      return job.filename == filename &&
          (job.isActive ||
              job.status == 'not_found' ||
              job.status == 'submitting' ||
              job.status == 'submission_unknown');
    });
  }

  bool canSubmit(String filename) {
    return hasLoadedHistory.value && !blocksSubmission(filename);
  }

  Future<void> loadHistory() async {
    if (isRefreshing.value) return;
    isRefreshing.value = true;
    try {
      final history = await _api.getComposeHistory();
      final merged = <DcComposeJob>[...history.jobs];
      for (final result in history.results) {
        if (merged.any((job) => job.id == result.id)) continue;
        merged.add(_jobFromResult(result));
      }
      merged.addAll(_localJobs.values);
      _replaceJobs(merged);
      historyUnavailable.value = false;
      hasLoadedHistory.value = true;
    } on ApiException catch (e) {
      historyUnavailable.value = true;
      throw ComposeSubmissionException(e.message);
    } catch (_) {
      historyUnavailable.value = true;
      throw const ComposeSubmissionException('执行历史读取失败');
    } finally {
      isRefreshing.value = false;
    }
  }

  Future<void> refreshActive() async {
    final active =
        jobs.where((job) => job.isActive || job.status == 'not_found').toList();
    for (final job in active) {
      await refreshJob(job.id);
    }
  }

  Future<DcComposeJob?> refreshJob(String id) async {
    if (id.startsWith('local-')) return _localJobs[id];
    try {
      final data = await _api.getComposeJob(id);
      var job = data.job ?? _jobFromQuery(id, data);
      if (job != null && job.result == null && data.result != null) {
        job = DcComposeJob(
          id: job.id,
          filename: job.filename,
          action: job.action,
          status: job.status,
          createdAt: job.createdAt,
          startedAt: job.startedAt,
          updatedAt: job.updatedAt,
          result: data.result,
          configSha256: job.configSha256.isEmpty
              ? data.result!.configSha256
              : job.configSha256,
        );
      }
      if (job != null) {
        DcComposeJob? previous;
        for (final item in jobs) {
          if (item.id == id) {
            previous = item;
            break;
          }
        }
        _merge(job);
        if (previous != null &&
            previous.isActive &&
            job.isTerminal &&
            job.result != null) {
          onTerminal?.call(job);
        }
        return job;
      }
    } catch (_) {
      // 单次查询失败不改变已有任务状态。
    }
    return null;
  }

  Future<DcComposeJob> submit(String filename, String action) async {
    if (!hasLoadedHistory.value) {
      throw const ComposeSubmissionException(
        '请先成功读取执行历史，确认是否已有任务；尚未提交。',
      );
    }
    if (blocksSubmission(filename)) {
      throw const ComposeSubmissionException(
        '该文件已有执行中或待确认任务，请先查看执行历史',
      );
    }

    final localId = 'local-${DateTime.now().microsecondsSinceEpoch}';
    final createdAt = DateTime.now().toIso8601String();
    final local = DcComposeJob(
      id: localId,
      filename: filename,
      action: action,
      status: 'submitting',
      createdAt: createdAt,
      startedAt: '',
      updatedAt: createdAt,
      result: null,
      configSha256: '',
    );
    _localJobs[localId] = local;
    _merge(local);

    try {
      final data = await _api.deployCompose(filename, action);
      if (data.jobID.isEmpty) {
        throw const ComposeSubmissionException(
          '提交响应未确认，任务可能已被接受。请先刷新执行历史核验，不要重复提交。',
        );
      }
      _localJobs.remove(localId);
      jobs.removeWhere((job) => job.id == localId);
      final confirmed = data.job ??
          DcComposeJob(
            id: data.jobID,
            filename: filename,
            action: action,
            status: 'queued',
            createdAt: createdAt,
            startedAt: '',
            updatedAt: createdAt,
            result: null,
            configSha256: '',
          );
      _merge(confirmed);
      return confirmed;
    } catch (_) {
      _localJobs[localId] = DcComposeJob(
        id: localId,
        filename: filename,
        action: action,
        status: 'submission_unknown',
        createdAt: createdAt,
        startedAt: '',
        updatedAt: DateTime.now().toIso8601String(),
        result: null,
        configSha256: '',
      );
      _merge(_localJobs[localId]!);
      throw const ComposeSubmissionException(
        '提交结果未知，任务可能已被接受。请先刷新执行历史核验，不要重复提交。',
      );
    }
  }

  void _merge(DcComposeJob job) {
    final index = jobs.indexWhere((item) => item.id == job.id);
    if (index >= 0) {
      jobs[index] = job;
    } else {
      jobs.add(job);
    }
    _sort();
  }

  void _replaceJobs(Iterable<DcComposeJob> values) {
    jobs.assignAll(values);
    _sort();
  }

  void _sort() {
    jobs.sort((a, b) {
      final left = b.updatedAt.isNotEmpty ? b.updatedAt : b.createdAt;
      final right = a.updatedAt.isNotEmpty ? a.updatedAt : a.createdAt;
      return left.compareTo(right);
    });
  }

  DcComposeJob _jobFromResult(DcComposeJobResult result) {
    return DcComposeJob(
      id: result.id,
      filename: result.filename,
      action: result.action,
      status: result.success
          ? 'succeeded'
          : (result.status.isEmpty ? 'failed' : result.status),
      createdAt: result.startedAt ?? result.finishedAt,
      startedAt: result.startedAt ?? '',
      updatedAt: result.finishedAt,
      result: result,
      configSha256: result.configSha256,
    );
  }

  DcComposeJob? _jobFromQuery(String id, DcComposeJobData data) {
    if (data.status.isEmpty) return null;
    return DcComposeJob(
      id: id,
      filename: data.result?.filename ?? '',
      action: data.result?.action ?? '',
      status: data.status,
      createdAt: data.result?.startedAt ?? data.result?.finishedAt ?? '',
      startedAt: data.result?.startedAt ?? '',
      updatedAt: data.result?.finishedAt ?? '',
      result: data.result,
      configSha256: data.result?.configSha256 ?? '',
    );
  }
}
