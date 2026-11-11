import 'package:docker_copilot_app/core/widget/widget_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializes the contract consumed by the native widget', () {
    const snapshot = WidgetSnapshot(
      serverName: 'n**.e******.c**',
      serverVersion: '2.10.0',
      containerCount: 3,
      runningCount: 2,
      updateCount: 1,
      imageCount: 4,
      backupCount: 2,
      updateContainers: [
        {'name': 'web', 'image': 'nginx:1.27'},
      ],
      watchedContainers: [
        {'name': 'web', 'isRunning': true},
      ],
      updatedAt: 1762800000000,
      lastSuccessfulAt: 1762799900000,
      isReachable: false,
      errorMessage: '连接超时',
    );

    final json = snapshot.toJson();

    expect(json['serverName'], 'n**.e******.c**');
    expect(json['containerCount'], 3);
    expect(json['runningCount'], 2);
    expect(json['updateCount'], 1);
    expect(json['updateContainers'], [
      {'name': 'web', 'image': 'nginx:1.27'},
    ]);
    expect(json['watchedContainers'], [
      {'name': 'web', 'isRunning': true},
    ]);
    expect(json['updatedAt'], 1762800000000);
    expect(json['lastSuccessfulAt'], 1762799900000);
    expect(json['isReachable'], isFalse);
    expect(json['errorMessage'], '连接超时');
  });
}
