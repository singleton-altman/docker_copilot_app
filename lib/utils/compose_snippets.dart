class ComposeSnippet {
  const ComposeSnippet({
    required this.id,
    required this.title,
    required this.group,
    required this.body,
  });

  final String id;
  final String title;
  final String group;
  final String body;
}

const composeSnippets = <ComposeSnippet>[
  ComposeSnippet(
    id: 'svc-nginx',
    title: 'Nginx',
    group: '服务模板',
    body: r'''
  nginx:
    image: nginx:alpine
    container_name: nginx
    ports:
      - "8080:80"
    volumes:
      - ./nginx/conf.d:/etc/nginx/conf.d:ro
      - ./nginx/html:/usr/share/nginx/html:ro
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'svc-redis',
    title: 'Redis',
    group: '服务模板',
    body: r'''
  redis:
    image: redis:7-alpine
    container_name: redis
    command: ["redis-server", "--appendonly", "yes"]
    ports:
      - "6379:6379"
    volumes:
      - ./redis/data:/data
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'svc-mysql',
    title: 'MySQL',
    group: '服务模板',
    body: r'''
  mysql:
    image: mysql:8
    container_name: mysql
    environment:
      MYSQL_ROOT_PASSWORD: change-me
      TZ: Asia/Shanghai
    ports:
      - "3306:3306"
    volumes:
      - ./mysql/data:/var/lib/mysql
      - ./mysql/conf.d:/etc/mysql/conf.d:ro
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'svc-postgres',
    title: 'PostgreSQL',
    group: '服务模板',
    body: r'''
  postgres:
    image: postgres:16-alpine
    container_name: postgres
    environment:
      POSTGRES_PASSWORD: change-me
      TZ: Asia/Shanghai
    ports:
      - "5432:5432"
    volumes:
      - ./postgres/data:/var/lib/postgresql/data
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'svc-mongo',
    title: 'MongoDB',
    group: '服务模板',
    body: r'''
  mongo:
    image: mongo:7
    container_name: mongo
    ports:
      - "27017:27017"
    volumes:
      - ./mongo/data:/data/db
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'svc-minio',
    title: 'MinIO',
    group: '服务模板',
    body: r'''
  minio:
    image: minio/minio
    container_name: minio
    command: server /data --console-address ":9001"
    environment:
      MINIO_ROOT_USER: admin
      MINIO_ROOT_PASSWORD: change-me
    ports:
      - "9000:9000"
      - "9001:9001"
    volumes:
      - ./minio/data:/data
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'svc-healthcheck',
    title: '带 healthcheck 的服务',
    group: '服务模板',
    body: r'''
  web:
    image: nginx:alpine
    container_name: web
    healthcheck:
      test: ["CMD", "wget", "-qO-", "http://127.0.0.1/"]
      interval: 30s
      timeout: 5s
      retries: 3
      start_period: 10s
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'frag-volume-rel',
    title: '相对路径挂载（可写）',
    group: '路径与卷',
    body: r'''
    volumes:
      - ./data:/data
''',
  ),
  ComposeSnippet(
    id: 'frag-volume-ro',
    title: '相对路径挂载（只读）',
    group: '路径与卷',
    body: r'''
    volumes:
      - ./config:/config:ro
''',
  ),
  ComposeSnippet(
    id: 'frag-volume-abs',
    title: '绝对路径挂载',
    group: '路径与卷',
    body: r'''
    volumes:
      - /volume1/docker/app:/data
''',
  ),
  ComposeSnippet(
    id: 'frag-volume-named',
    title: '命名卷',
    group: '路径与卷',
    body: r'''
    volumes:
      - app_data:/data

volumes:
  app_data:
''',
  ),
  ComposeSnippet(
    id: 'frag-volume-sock',
    title: '挂载 Docker socket',
    group: '路径与卷',
    body: r'''
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
''',
  ),
  ComposeSnippet(
    id: 'frag-volume-tz',
    title: '挂载本机时区',
    group: '路径与卷',
    body: r'''
    volumes:
      - /etc/localtime:/etc/localtime:ro
''',
  ),
  ComposeSnippet(
    id: 'frag-port',
    title: '端口映射',
    group: '网络与端口',
    body: r'''
    ports:
      - "8080:80"
''',
  ),
  ComposeSnippet(
    id: 'frag-port-local',
    title: '仅本机端口映射',
    group: '网络与端口',
    body: r'''
    ports:
      - "127.0.0.1:8080:80"
''',
  ),
  ComposeSnippet(
    id: 'frag-host-network',
    title: '使用宿主网络',
    group: '网络与端口',
    body: r'''
    network_mode: host
''',
  ),
  ComposeSnippet(
    id: 'frag-env',
    title: '环境变量',
    group: '环境与配置',
    body: r'''
    environment:
      TZ: Asia/Shanghai
''',
  ),
  ComposeSnippet(
    id: 'frag-env-file',
    title: '引用 .env 文件',
    group: '环境与配置',
    body: r'''
    env_file:
      - .env
''',
  ),
  ComposeSnippet(
    id: 'frag-command',
    title: '自定义启动命令',
    group: '环境与配置',
    body: r'''
    command: ["--flag", "value"]
''',
  ),
  ComposeSnippet(
    id: 'frag-restart',
    title: '自动重启策略',
    group: '环境与配置',
    body: r'''
    restart: unless-stopped
''',
  ),
  ComposeSnippet(
    id: 'frag-labels-traefik',
    title: 'Traefik 反代标签',
    group: '环境与配置',
    body: r'''
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.app.rule=Host(`app.example.com`)"
      - "traefik.http.services.app.loadbalancer.server.port=80"
''',
  ),
];

List<(String, List<ComposeSnippet>)> groupedComposeSnippets() {
  final order = <String>[];
  final groups = <String, List<ComposeSnippet>>{};
  for (final snippet in composeSnippets) {
    if (!groups.containsKey(snippet.group)) {
      order.add(snippet.group);
      groups[snippet.group] = [];
    }
    groups[snippet.group]!.add(snippet);
  }
  return order.map((group) => (group, groups[group]!)).toList();
}

String insertComposeSnippet(String content, ComposeSnippet snippet) {
  final body = _normalizeSnippet(
    snippet.body,
    content.trim().isEmpty,
  );
  final trimmed = content.replaceAll(RegExp(r'\n+$'), '');
  if (trimmed.isEmpty) return body;
  return '$trimmed\n\n$body';
}

String? composeSnippetWarning(String content) {
  final trimmed = content.trim();
  if (trimmed.isEmpty) return null;
  final hasServices =
      trimmed.split('\n').any((line) => line.trim() == 'services:');
  return hasServices ? null : '当前文件没有顶层 services: 节点，插入的服务模板可能需要手动调整层级。';
}

String _normalizeSnippet(String text, bool isNewDocument) {
  final lines = text.split('\n');
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }
  if (isNewDocument && lines.isNotEmpty) {
    final firstLine = lines.first;
    final indent = firstLine.length - firstLine.trimLeft().length;
    if (indent == 2) {
      return (['services:', ...lines]).join('\n');
    }
  }
  return lines.join('\n');
}
