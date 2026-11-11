import 'dart:convert';
import 'dart:io';

import 'package:docker_copilot_app/model/dc_compose_models.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> fixture(String name) {
  final file = File('docs/contracts/fixtures/$name.json');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  test('new history preserves active jobs, fingerprints and service states',
      () {
    final history = DcComposeHistoryData.fromJson(
      fixture('compose-history-new'),
    );

    expect(history.results, isEmpty);
    expect(history.jobs, hasLength(2));
    expect(history.jobs.first.isActive, isTrue);
    expect(history.jobs.first.status, 'running');
    expect(history.jobs.last.isTerminal, isTrue);
    expect(
      history.jobs.last.configSha256,
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    expect(history.jobs.last.result?.services.last.isHealthy, isTrue);
  });

  test('legacy history decodes without new optional fields', () {
    final history = DcComposeHistoryData.fromJson(
      fixture('compose-history-legacy'),
    );

    expect(history.jobs, isEmpty);
    expect(history.results.single.id, 'legacy-job');
    expect(history.results.single.success, isTrue);
    expect(history.results.single.status, isEmpty);
    expect(history.results.single.configSha256, isEmpty);
    expect(history.results.single.services, isEmpty);
  });

  test('running query keeps an active job without inventing a result', () {
    final data = DcComposeJobData.fromJson(fixture('compose-job-running'));

    expect(data.done, isFalse);
    expect(data.status, 'running');
    expect(data.job?.isActive, isTrue);
    expect(data.result?.success, isFalse);
    expect(data.result?.steps, isEmpty);
    expect(data.result?.services, isEmpty);
  });

  test('succeeded query carries fingerprint, steps and service state', () {
    final data = DcComposeJobData.fromJson(fixture('compose-job-succeeded'));

    expect(data.done, isTrue);
    expect(data.status, data.job?.status);
    expect(data.job?.isTerminal, isTrue);
    expect(data.result?.configSha256, data.job?.configSha256);
    expect(data.result?.steps.single.stage, 'ps');
    expect(data.result?.services.single.state, 'running');
  });

  test('interrupted remains terminal and never implies a confirmed success',
      () {
    final data = DcComposeJobData.fromJson(fixture('compose-job-interrupted'));

    expect(data.done, isTrue);
    expect(data.status, 'interrupted');
    expect(data.job?.isTerminal, isTrue);
    expect(data.result?.success, isFalse);
    expect(data.job?.configSha256, isNotEmpty);
  });

  test('not found does not become success or an indefinite active job', () {
    final data = DcComposeJobData.fromJson(fixture('compose-job-not-found'));

    expect(data.done, isFalse);
    expect(data.status, 'not_found');
    expect(data.job, isNull);
    expect(data.result?.success, isFalse);
  });

  test('legacy top-level payloads still take precedence over job results', () {
    final data = DcComposeJobData.fromJson({
      'done': true,
      'status': 'succeeded',
      'result': {
        'id': 'legacy-top-level',
        'success': true,
        'status': 'succeeded',
        'configSha256': 'legacy-sha',
      },
      'job': {
        'id': 'legacy-top-level',
        'status': 'succeeded',
        'result': {
          'id': 'legacy-top-level',
          'success': false,
          'status': 'succeeded',
          'configSha256': 'job-sha',
        },
      },
    });

    expect(data.result?.configSha256, 'legacy-sha');
  });
}
