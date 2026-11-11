import 'package:docker_copilot_app/utils/config_fingerprint.dart';

String composeActionDescription(
  String action, {
  required String savedContent,
  required bool hasUnsavedChanges,
}) {
  final base = switch (action) {
    'deploy' => '先拉取镜像再启动，拉取失败的个别镜像不会阻断启动。',
    'up' => '使用本地镜像启动容器。',
    'down' => '停止并移除该文件管理的容器，这是破坏性操作。',
    'restart' => '重启该文件管理的容器。',
    'pull' => '只拉取镜像，不改变容器。',
    _ => action,
  };
  if (action != 'deploy' && action != 'up') return base;

  final shortFingerprint = sha256Hex(savedContent).substring(0, 16);
  if (hasUnsavedChanges) {
    return '$base\n\n注意：编辑器有未保存修改，本次执行仍使用服务端已保存内容'
        '（指纹 $shortFingerprint）。如需执行当前编辑内容，请先保存。';
  }
  return '$base\n\n本次提交内容指纹：$shortFingerprint（以服务端保存内容为准）。';
}
