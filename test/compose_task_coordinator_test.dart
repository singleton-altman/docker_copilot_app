import 'package:docker_copilot_app/core/tasks/compose_task_api.dart';
import 'package:docker_copilot_app/core/tasks/compose_task_coordinator.dart';
import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeComposeTaskApi implements ComposeTaskApi {
  DcComposeHistoryData history = const DcComposeHistoryData(
    results: [],
    jobs: [],
  );
  DcComposeDeployData? deployResponse;
  Object? deployError;
  DcComposeJobData? jobResponse;
  int deployCalls = 0;

  @override
  Future<DcComposeHistoryData> getComposeHistory() async => history;

  @override
  Future<DcComposeDeployData> deployCompose(
    String filename,
    String action,
  ) async {
    deployCalls++;
    if (deployError != null) throw deployError!;
    return deployResponse ??
        const DcComposeDeployData(jobID: 'job-default', job: null);
  }

  @override
  Future<DcComposeJobData> getComposeJob(String jobId) async {
    return jobResponse ??
        const DcComposeJobData(
          done: false,
          result: null,
          status: 'not_found',
          job: null,
        );
  }
}

DcComposeJob makeJob({
  String id = 'job-1',
  String filename = 'web.yaml',
  String status = 'running',
  String configSha256 = '',
}) {
  return DcComposeJob(
    id: id,
    filename: filename,
    action: 'deploy',
    status: status,
    createdAt: '2026-11-11T10:00:00Z',
    startedAt: '',
    updatedAt: '2026-11-11T10:00:00Z',
    result: null,
    configSha256: configSha256,
  );
}

DcComposeJobResult makeResult({
  String id = 'job-1',
  String filename = 'web.yaml',
  bool success = true,
  String status = 'succeeded',
}) {
  return DcComposeJobResult(
    id: id,
    filename: filename,
    action: 'deploy',
    success: success,
    output: 'ok',
    steps: const [],
    finishedAt: '2026-11-11T10:00:02Z',
    createdAt: '2026-11-11T10:00:00Z',
    startedAt: '2026-11-11T10:00:01Z',
    status: status,
    configSha256: 'abc123',
    services: const [],
  );
}

void main() {
  test('loads history and derives status from legacy results', () async {
    final api = FakeComposeTaskApi()
      ..history = DcComposeHistoryData(
        results: [makeResult()],
        jobs: const [],
      );
    final coordinator = ComposeTaskCoordinator(api);

    await coordinator.loadHistory();

    expect(coordinator.hasLoadedHistory.value, isTrue);
    expect(coordinator.jobs, hasLength(1));
    expect(coordinator.jobs.single.status, 'succeeded');
  });

  test('submit requires a successful history load', () async {
    final coordinator = ComposeTaskCoordinator(FakeComposeTaskApi());

    await expectLater(
      coordinator.submit('web.yaml', 'deploy'),
      throwsA(isA<ComposeSubmissionException>()),
    );
  });

  test('blocks duplicate submission for an active file', () async {
    final api = FakeComposeTaskApi()
      ..history = DcComposeHistoryData(
        results: const [],
        jobs: [makeJob()],
      );
    final coordinator = ComposeTaskCoordinator(api);
    await coordinator.loadHistory();

    await expectLater(
      coordinator.submit('web.yaml', 'deploy'),
      throwsA(isA<ComposeSubmissionException>()),
    );
    expect(api.deployCalls, 0);
  });

  test('latestJobFor can skip jobs without a config fingerprint', () async {
    final api = FakeComposeTaskApi()
      ..history = DcComposeHistoryData(
        results: const [],
        jobs: [
          makeJob(id: 'without-fingerprint'),
          makeJob(id: 'with-fingerprint', configSha256: 'abc123'),
        ],
      );
    final coordinator = ComposeTaskCoordinator(api);
    await coordinator.loadHistory();

    expect(coordinator.latestJobFor('web.yaml')?.id, 'without-fingerprint');
    expect(
      coordinator.latestJobFor('web.yaml', requireFingerprint: true)?.id,
      'with-fingerprint',
    );
  });

  test('merges confirmed submission response', () async {
    final api = FakeComposeTaskApi()
      ..deployResponse = DcComposeDeployData(
        jobID: 'job-2',
        job: makeJob(id: 'job-2', status: 'queued'),
      );
    final coordinator = ComposeTaskCoordinator(api);
    await coordinator.loadHistory();

    final submitted = await coordinator.submit('web.yaml', 'deploy');

    expect(submitted.id, 'job-2');
    expect(coordinator.jobs.any((job) => job.id == 'job-2'), isTrue);
  });

  test('unconfirmed submission becomes submission_unknown and blocks retry',
      () async {
    final api = FakeComposeTaskApi()..deployError = Exception('timeout');
    final coordinator = ComposeTaskCoordinator(api);
    await coordinator.loadHistory();

    await expectLater(
      coordinator.submit('web.yaml', 'deploy'),
      throwsA(isA<ComposeSubmissionException>()),
    );

    expect(coordinator.jobs.single.status, 'submission_unknown');
    expect(coordinator.blocksSubmission('web.yaml'), isTrue);
    await expectLater(
      coordinator.submit('web.yaml', 'deploy'),
      throwsA(isA<ComposeSubmissionException>()),
    );
    expect(api.deployCalls, 1);
  });

  test('refreshJob merges terminal result', () async {
    final api = FakeComposeTaskApi()
      ..jobResponse = DcComposeJobData(
        done: true,
        result: makeResult(),
        status: 'succeeded',
        job: makeJob(status: 'succeeded'),
      );
    final coordinator = ComposeTaskCoordinator(api);

    final updated = await coordinator.refreshJob('job-1');

    expect(updated?.status, 'succeeded');
    expect(coordinator.jobs.single.status, 'succeeded');
  });

  test('reset clears server-scoped task state', () async {
    final api = FakeComposeTaskApi()
      ..history = DcComposeHistoryData(
        results: const [],
        jobs: [makeJob()],
      );
    final coordinator = ComposeTaskCoordinator(api);
    await coordinator.loadHistory();
    expect(coordinator.jobs, isNotEmpty);

    coordinator.reset();

    expect(coordinator.jobs, isEmpty);
    expect(coordinator.hasLoadedHistory.value, isFalse);
    expect(coordinator.historyUnavailable.value, isFalse);
  });

  test('fires onTerminal only when an active job becomes terminal', () async {
    final api = FakeComposeTaskApi()
      ..history = DcComposeHistoryData(
        results: const [],
        jobs: [makeJob()],
      );
    DcComposeJob? notified;
    final coordinator = ComposeTaskCoordinator(
      api,
      onTerminal: (job) => notified = job,
    );
    await coordinator.loadHistory();

    api.jobResponse = DcComposeJobData(
      done: true,
      result: makeResult(),
      status: 'succeeded',
      job: makeJob(status: 'succeeded'),
    );
    await coordinator.refreshJob('job-1');

    expect(notified?.status, 'succeeded');
  });
}
