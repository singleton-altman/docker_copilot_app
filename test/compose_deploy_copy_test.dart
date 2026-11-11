import 'package:docker_copilot_app/utils/compose_deploy_copy.dart';
import 'package:docker_copilot_app/utils/config_fingerprint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const content = 'services:\n  web:\n    image: nginx\n';

  test('shows the saved content fingerprint for deploy and up', () {
    final expected = sha256Hex(content).substring(0, 16);

    for (final action in ['deploy', 'up']) {
      expect(
        composeActionDescription(
          action,
          savedContent: content,
          hasUnsavedChanges: false,
        ),
        contains('本次提交内容指纹：$expected'),
      );
    }
  });

  test('warns that unsaved edits will not be executed', () {
    final text = composeActionDescription(
      'deploy',
      savedContent: content,
      hasUnsavedChanges: true,
    );

    expect(text, contains('编辑器有未保存修改'));
    expect(text, contains('本次执行仍使用服务端已保存内容'));
    expect(text, contains('如需执行当前编辑内容，请先保存。'));
  });

  test('keeps pull and down copy free of a submit fingerprint', () {
    expect(
      composeActionDescription(
        'pull',
        savedContent: content,
        hasUnsavedChanges: true,
      ),
      '只拉取镜像，不改变容器。',
    );
    expect(
      composeActionDescription(
        'down',
        savedContent: content,
        hasUnsavedChanges: true,
      ),
      '停止并移除该文件管理的容器，这是破坏性操作。',
    );
  });
}
