import 'package:docker_copilot_app/utils/server_mask.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('masks every hostname label', () {
    expect(
      maskServerHost('https://nas.example.com/manager'),
      'n**.e******.c**',
    );
  });

  test('masks IP labels without keeping the port', () {
    expect(maskServerHost('http://192.168.1.20:12712'), '1**.1**.1*.2*');
  });

  test('handles empty and invalid server values', () {
    expect(maskServerHost(''), '未配置服务器');
    expect(maskServerHost('https://bad host'), '未知服务器');
  });
}
