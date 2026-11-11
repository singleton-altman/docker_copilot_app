/// 规范化服务端根地址：
/// - 缺协议时补 https
/// - 去掉末尾斜杠
/// - 去掉 Web 管理入口 `/manager`
/// - 丢弃 query / fragment
String normalizeServerHost(String input) {
  var value = input.trim();
  if (value.isEmpty) return value;
  final lower = value.toLowerCase();
  if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
    if (value.contains('://')) return '';
    value = 'https://$value';
  }
  if (RegExp(r'\s').hasMatch(value)) return '';

  final uri = Uri.tryParse(value);
  final scheme = uri?.scheme.toLowerCase();
  if (uri == null ||
      uri.host.isEmpty ||
      uri.host.contains(' ') ||
      (scheme != 'http' && scheme != 'https')) {
    return '';
  }

  var path = uri.path;
  if (path == '/manager' ||
      path == '/manager/' ||
      path.startsWith('/manager/')) {
    path = path.substring('/manager'.length).replaceAll(RegExp(r'/+$'), '');
  } else {
    path = path.replaceAll(RegExp(r'/+$'), '');
  }

  return '$scheme://${uri.authority}$path';
}
