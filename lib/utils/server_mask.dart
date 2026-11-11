String maskServerHost(String server) {
  var value = server.trim();
  if (value.isEmpty) return '未配置服务器';
  if (RegExp(r'\s').hasMatch(value)) return '未知服务器';
  if (!value.startsWith('http://') && !value.startsWith('https://')) {
    value = 'https://$value';
  }
  final uri = Uri.tryParse(value);
  final scheme = uri?.scheme.toLowerCase();
  final host = uri?.host ?? '';
  if (host.isEmpty || (scheme != 'http' && scheme != 'https')) {
    return '未知服务器';
  }
  return host.split('.').map((label) {
    if (label.isEmpty) return '';
    final stars = label.length > 1 ? label.length - 1 : 1;
    return '${label[0]}${'*' * stars}';
  }).join('.');
}
