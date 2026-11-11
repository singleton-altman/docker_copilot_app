# Docker Copilot 客户端全量对比：Swift ↔ Flutter

- 日期：2026-11-11
- 目标：以 Swift 客户端为参考实现，给出 Flutter 的全量差距、优先级、实施顺序和验收标准。
- 结论：Swift 已是完整的一等客户端；Flutter 不是“少几个页面”，而是 API 覆盖、任务模型、多服务器身份、安全边界和测试体系整体落后一代。
- 本文档是实施基线。后续每个能力项的状态变化都应同步更新本文档和 `docs/parity-matrix.json`。

## 0. 基线

| 项目 | 版本 / 提交 | 平台 | 说明 |
| --- | --- | --- | --- |
| Swift App | `cbb0ac0`，2.10.0 (116) | iOS 17+，iPhone/iPad，Widget | 参考实现，四阶段验收文档齐全 |
| Flutter App | `81847c8`，2.10.0+10002 | Android / iOS / OpenHarmony | 本次实施对象 |
| Server | `bc371ee`，v2.5.0 | Linux amd64/arm64 | API 与 Compose 契约的提供方 |
| Web | `63a385e` | 内嵌于 server `/manager` | 功能最全的 Web 客户端 |

仓库根目录：

- Swift：`/Users/junchen/Desktop/AltmanTech/docker_copilot_app_swift`
- Flutter：`/Users/junchen/Desktop/AltmanTech/docker_copilot_app`
- Server：`/Users/junchen/Desktop/AltmanTech/docker_copilot_server`
- Web：`/Users/junchen/Desktop/AltmanTech/docker_copilot_web`

参考文档：

- `docker_copilot_app_swift/docs/project-evolution-roadmap.md`
- `docker_copilot_app_swift/docs/compose-lifecycle-contract.md`
- `docker_copilot_app_swift/docs/evolution-phase-1-acceptance.md`
- `docker_copilot_app_swift/docs/evolution-phase-2-acceptance.md`
- `docker_copilot_app_swift/docs/evolution-phase-3-acceptance.md`
- `docker_copilot_app_swift/docs/evolution-phase-4-acceptance.md`
- `docker_copilot_app_swift/docs/evolution-phase-3-4-plan.md`

方法论：静态代码审阅 + 现有验收文档 + 本地构建验证；未做真机交互回归，标注为“需运行时确认”的项仍需补实测。

## 1. 总体结论

| 维度 | Swift | Flutter | 结论 |
| --- | --- | --- | --- |
| API 端点覆盖 | 除 release/icons/program 外的客户端相关端点全部覆盖 | stats/logs/update/compose/MCP 数据层与对应页面已接 | 核心 API 已追平 |
| Compose | 文件、编辑、校验、历史、回滚、回收站、部署、任务协调器 | 列表/编辑/保存/校验/删除/回收站/版本/回滚/部署/历史/协调器/片段/格式化/高亮/文件导入/影响提示已接 | 核心闭环已通 |
| 多服务器 | 稳定 `serverID`、按服务器隔离缓存/关注/忽略/Widget | `serverId`、多配置、切换、隔离缓存/关注/忽略、头像、文件导入导出、关注名称回填、双端 Widget 已接 | 核心已通 |
| 任务可靠性 | SwiftData 持久化 + 服务器级协调器 + 重入恢复 | Hive 持久化更新任务 + 服务器级协调器 + 重启恢复 | 核心可靠性已追平 |
| 容器观测 | 资源指标、结构化日志、过滤、导出 | stats/logs/搜索/过滤/复制/资源卡片已接；日志导出待补 | 基本闭环，细节待补 |
| 安全 | 网络日志白名单、导出默认不含密钥 | 网络日志已脱敏；密钥已迁移到系统安全存储，无插件平台回退 Hive | P0 主项已闭环 |
| 测试 | 11 个测试文件 + 四阶段验收 | 25 个测试文件、104 项测试，缺 UI/集成回归 | 单测与关键契约覆盖已建立，UI 回归待补 |
| 版本/发布 | 2.10.0，Xcode 工程与 CI | 2.10.0；CI 已对齐 3.38.2 | 用户可见版本已对齐，build number 保留平台独立 |

一句话：**Flutter 要实现的是“可信的移动运维台”，不是“把 Swift 页面翻译一遍”。**

## 1.1 实施进度（2026-11-11）

已完成：

- 全量对比文档与 `docs/parity-matrix.json`。
- 网络日志脱敏：移除请求/响应体输出，只保留方法、路径、状态码、耗时和响应字节数。
- 统一错误模型 `ApiException`：网络/超时/401/403/业务/解码/不支持分类。
- 稳定服务器身份与多服务器存储：旧 Hive 单服务器配置自动迁移，`serverId` 持久化，按 host 去重。
- API 数据层：stats、logs、update cancel、update history、compose 全套只读/写入端点、MCP 配置端点。
- 容器资源指标卡片：CPU/内存/网络/磁盘 IO/进程数，5 秒刷新，停止容器自动降级。
- 容器日志页：tail、时间戳、搜索、复制、行号与错误重试。
- 更新中断：进度页与服务器更新记录页均可发起中断；服务器记录展示阶段、状态、错误和可中断标记。
- Compose 只读闭环：文件列表、只读内容预览、执行历史、任务详情（步骤/输出/服务状态/配置指纹）、服务器级任务协调器。
- Compose 写入闭环：编辑、保存、校验、删除/回收站/恢复、版本历史/回滚、deploy/up/down/restart/pull 部署菜单。
- MCP 配置页：开关、访问密钥、端点展示/复制、保存热生效、旧服务端版本提示。
- 多服务器管理：服务器列表、新增/编辑/删除、切换登录、当前标记、注销保留配置；切换时清空旧服务器数据。
- 容器列表：全部/运行中/已停止/待更新/关注筛选，按名称/状态排序，关注星标，更新忽略。
- 容器模型补齐 `usingImageIsID`、`composeProject`、`composeService`；镜像 ID 引用与 Compose 标签在列表/详情中降级展示。
- 容器批量操作：选择模式、全选、批量启动/停止/重启。
- 更新任务持久化：按服务器写入 Hive，App 重启后恢复未完成任务并继续轮询。
- Compose 编辑器：服务模板/片段库、结构感知格式化（缩进归一化、端口映射自动加引号）。
- 凭据安全存储：服务器密钥迁移到 `flutter_secure_storage`，旧 Hive 明文自动迁移并清除；无插件平台回退 Hive。
- 本地通知：容器更新完成/失败、Compose 执行完成/失败发送系统通知；设置页可开关。
- 配置导入/导出：Swift 兼容 JSON，默认不含密钥；支持原生文件选择与剪贴板两种方式，按 host 合并并保留已有密钥。
- Compose 语法高亮：键、字符串、字面量、注释、列表标记分色；输入法组合态自动回退普通渲染。
- 服务器头像：从相册选择、缩放到 512px、复制到应用文档目录并持久化；配置导入导出携带 `logoPath`。
- Compose 配置指纹对比：编辑器内容与最近一次带指纹的部署任务实时比较 SHA-256，部署后改动会显示不一致提示。
- 部署确认补齐影响提示：区分“拉取最新并启动/用本地镜像启动”，展示服务端已保存内容指纹；有未保存修改时明确提示不会执行编辑器文本。
- Compose 编辑器显式撤销/重做：按输入间隔合并快照，格式化和片段插入也可一步撤回，历史上限 100 条。
- 服务器配置原生文件导入/导出：保存/选择 JSON 文件，插件不可用时自动回退剪贴板。
- 旧服务端兼容：备份恢复优先新 JSON body 路由，404/405 才回退旧路径；删除备份同样双路由。
- 仪表盘数据新鲜度：刷新失败保留旧数据，显示最后成功时间与错误，可一键重试。
- 首页关注容器区块：关注记录升级为 ID + 名称，容器重建换 ID 后按名称回填；支持首页快捷管理。
- Compose 文件导入：本地选择 yml/yaml，限制 1MB 与 UTF-8，重名确认覆盖，服务端先校验再保存。
- 镜像批量清理：无标签镜像、未使用镜像两个明确入口，空集合不再发请求。
- 外观设置：跟随系统/浅色/深色持久化，启动时恢复上次选择。
- 地址规范化：拒绝非 http/https 与非法主机，支持大写协议、`/manager` 子路径和自定义反代子路径。
- 隐私合规：新增隐私政策页与设置入口；首次登录或新增服务器前弹出一次性同意确认并持久化。
- Android 主屏 Widget：容器总数/运行数/待更新数、数据时间与不可达提示；服务器地址按 host 分段脱敏。
- Widget 快照发布：容器刷新成功后写入原生共享存储并刷新组件；失败保留上次数据时间。
- iOS WidgetKit：新增 `DockerCopilotWidgetExtension`、App Group 快照存储与 WidgetKit 刷新；扩展已嵌入 App，模拟器占位渲染成功。真机发布前需在 Apple Developer 配置 `group.com.dongs.dockercopilot` 并重新签名。
- 本地崩溃日志：捕获 `FlutterError` 与 `PlatformDispatcher` 未处理异常，脱敏后写入 Hive，保留最近 50 条；设置页可查看、复制、清空。
- 远程崩溃上报：用户同意隐私政策后初始化 Bugly；原生崩溃自动上报，Flutter 未处理异常经原生通道上报；未同意前保持关闭。
- 共享契约 fixtures：以 server 仓库为事实源，Flutter 复制样本覆盖新旧历史、running/succeeded/interrupted/not_found。
- 无障碍：首页统计卡、快速操作卡和资源指标提供读屏语义；关键图标控件保留语义名称。
- 容器日志导出：按 50000 行重新拉取完整日志，失败时回退当前内容；保存为安全文件名的 `.log`。
- 95 个 Flutter 测试通过；`flutter analyze` 无 error（新文件无告警，整体仍仅剩既有 info/warning）。
- Android release CI 的 Flutter 版本从 3.32.8 对齐到 3.38.2（待远端构建实测）。
- Android 构建基线升级并验证：Kotlin 2.1.0、AGP 8.9.1、Gradle 8.11.1，`flutter build apk --debug` 多次成功。
- iOS 模拟器构建通过：`flutter build ios --simulator --no-codesign`；file_picker 仅保留文档选择，关闭未使用的相册/音频 Pod 依赖。
- Android 模拟器冒烟：APK 安装并启动无崩溃，`DockerCopilotWidgetProvider` 已在系统中注册。
- iOS 模拟器冒烟：Runner 启动成功，`DockerCopilotWidgetExtension` 已嵌入并由 WidgetKit 完成 systemSmall/systemMedium 占位渲染。

尚未完成（按优先级）：

- 本地化专项；iOS/Swift 与 Flutter 的长期平台分工。

## 2. 能力矩阵

图例：✅ 已具备；◐ 部分具备/需运行时确认；❌ 缺失；N/A 不适用。

### 2.1 认证、会话与服务器

| 能力 | 服务端 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- | --- |
| 登录 | `POST /api/auth` | ✅ | ✅ | Flutter 使用 `application/x-www-form-urlencoded` | P0 |
| Token 注入 | JWT Bearer | ✅ | ✅ | Flutter 通过 Dio interceptor | P0 |
| 自动登录 | — | ✅ | ✅ | Flutter 从 Hive 读取 host/key | P1 |
| 注销 | — | ✅ | ✅ | Flutter 删除 Hive 配置 | P1 |
| 多服务器 | — | ✅ | ✅ | 服务器列表、切换、按服务器隔离状态与任务 | P0 |
| 稳定服务器身份 | — | ✅ `User.serverID` | ✅ `serverId` | 地址变化不改变服务器身份 | P0 |
| 地址规范化 | — | ✅ 剥离 `/manager` 等 | ✅ | 支持大小写协议、`/manager` 子路径、反代子路径；拒绝非法协议 | P1 |
| 旧服务端兼容 | — | ✅ 备份恢复/删除旧路由回退 | ✅ | 新 JSON 路由优先，404/405 才回退旧路径 | P1 |
| 统一错误模型 | — | ✅ `DockerCopilotError` + friendlyMessage | ✅ `ApiException` | 网络/超时/401/403/业务/解码/不支持分类 | P0 |
| 敏感凭据存储 | — | ◐ SwiftData（Keychain 迁移延期） | ✅ 系统安全存储；无插件平台回退 Hive | 旧明文自动迁移 | P0 |
| 隐私政策/合规 | — | ✅ | ✅ | 隐私页 + 首次连接同意，记录在 Hive | P2 |

### 2.2 仪表盘

| 能力 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- |
| 容器/镜像/备份/任务概览 | ✅ | ✅ | Flutter 首页已有大卡/小卡 | — |
| 数据时间与连接失败提示 | ✅ `lastSuccessfulAt` / `lastErrorMessage` | ✅ | 失败保留旧数据并显示最后成功时间，可重试 | P1 |
| 快速操作（容器/镜像/更新/备份/MCP） | ✅ | ✅ | Compose/MCP/更新/备份入口齐全 | P1 |
| 关注容器 | ✅ SwiftData，按服务器隔离 | ✅ | 首页区块 + ID/名称双匹配，容器重建换 ID 后回填 | P1 |
| 系统信息 | ✅ | ✅ | 展示 App 版本、服务器版本、反馈入口 | P2 |
| 问题反馈 | ✅ | ✅ | 首页系统信息区入口 | P2 |
| 正在进行的更新 | ✅ | ✅ | Flutter 有更新任务卡 | — |

### 2.3 容器

| 能力 | 服务端 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- | --- |
| 容器列表 | `GET /api/containers` | ✅ | ✅ | 模型与列表能力已补齐 | P1 |
| 搜索 | — | ✅ | ✅ | Flutter 支持名称/ID/镜像搜索 | — |
| 运行/停止筛选 | — | ✅ | ✅ | Flutter 有 running/stopped 分段 | — |
| 待更新/无需更新筛选 | — | ✅ | ✅ | 列表筛选条 | P1 |
| 排序 | — | ✅ | ✅ | 默认/名称/运行状态 | P2 |
| 批量启停/重启 | — | ✅ | ✅ | 列表选择模式 + 全选 | P2 |
| 容器详情 | — | ✅ | ✅ | Flutter 详情页较大但功能面窄 | — |
| 启动/停止/重启 | ✅ | ✅ | ✅ | — | — |
| 重命名 | ✅ | ✅ | ✅ | — | — |
| 更新容器 | ✅ | ✅ | ✅ | — | — |
| 更新中断 | `POST .../update/cancel` | ✅ | ✅ | 进度页与服务器记录页均可中断 | P1 |
| 更新进度 | `GET /api/progress/:id` | ✅ | ✅ | Flutter 轮询在控制器内存 | P1 |
| 更新记录/历史 | `GET /api/container/updates` | ❌ | ✅ | Flutter 已接服务器记录页；Swift 仍用本地 SwiftData | P1 |
| 资源指标 | `GET /api/container/stats` | ✅ CPU/内存/网络/磁盘/进程 | ✅ 同左 | 服务端 v2.2.0+ | P1 |
| 容器日志 | `GET /api/container/:id/logs` | ✅ tail/时间戳/搜索/级别/复制/导出 | ✅ tail/时间戳/搜索/复制/导出 | 级别过滤待补 | P2 |
| 关注/忽略 | — | ✅ | ✅ | 关注星标、忽略更新 | P2 |
| Compose 标签展示 | `composeProject` / `composeService` | ✅ | ✅ | 列表显示项目/服务 | P2 |
| 镜像 ID 引用降级 | `usingImageIsID` | ✅ | ✅ | 避免把 sha256 当 tag 预填 | P1 |

### 2.4 镜像

| 能力 | 服务端 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- | --- |
| 镜像列表 | `GET /api/images` | ✅ | ✅ | — | — |
| 删除镜像 | `DELETE /api/image/:id` | ✅ 支持 force | ✅ 支持 force | — | — |
| 清理无 tag 镜像 | 复用删除接口 | ✅ | ✅ | AppBar 批量清理菜单，空集合不请求 | P2 |
| 清理未使用镜像 | 复用删除接口 | ✅ | ✅ | AppBar 批量清理菜单 | P2 |
| Docker Hub / Registry 标签获取 | 外部 registry | ✅ | ✅ `docker_tag_service.dart` | 需确认错误与限流处理 | P2 |

### 2.5 备份

| 能力 | 服务端 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- | --- |
| 创建 JSON 备份 | `GET /api/container/backup` | ✅ | ✅ | — | — |
| 创建 Compose 备份 | `GET /api/container/backup2compose` | ✅ | ✅ | 仅备份，不是 Compose 管理 | — |
| 备份列表 | `GET /api/container/listBackups` | ✅ | ✅ | — | — |
| 恢复备份 | `POST /api/container/backups/restore` | ✅ 新+旧路由 | ✅ 新+旧 | 新 JSON body 优先，404/405 回退旧路径 | P1 |
| 删除备份 | `DELETE /api/container/backups` | ✅ 新+旧路由 | ✅ 新+旧 | — | — |
| 恢复前确认/风险说明 | — | ✅ | ✅ | 明确说明覆盖当前容器配置并重建容器、可能短暂中断 | P2 |

### 2.6 Compose（完整闭环）

| 能力 | 服务端 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- | --- |
| 文件列表 | `GET /api/compose/files` | ✅ | ✅ | 单层 `.yml/.yaml/.env` | P1 |
| 读取文件 | `GET /api/compose/file` | ✅ | ✅ | 只读预览 | P1 |
| 新建/保存 | `PUT /api/compose/file` | ✅ | ✅ | 保存前服务端自动备份 | P1 |
| 校验 | `POST /api/compose/validate` | ✅ | ✅ | 保存前可手动校验 | P1 |
| 删除/回收站 | `DELETE /api/compose/file` / `GET /api/compose/trash` | ✅ | ✅ | 软删除可恢复 | P1 |
| 恢复回收站 | `POST /api/compose/restore` | ✅ | ✅ | — | P1 |
| 版本历史 | `GET /api/compose/versions` | ✅ | ✅ | 每文件最多 20 份备份 | P1 |
| 回滚 | `POST /api/compose/rollback` | ✅ | ✅ | 回滚前再备份 | P1 |
| 部署 | `POST /api/compose/deploy` | ✅ | ✅ | deploy/up/down/restart/pull | P1 |
| 任务查询 | `GET /api/compose/job` | ✅ | ✅ | 任务详情含步骤/输出/服务状态 | P1 |
| 执行历史 | `GET /api/compose/history` | ✅ | ✅ | `jobs` + 旧 `results` | P1 |
| 任务协调器 | — | ✅ | ✅ | 提交未知、防重复、历史恢复 | P1 |
| 本地文件导入 | — | ✅ 文档选择器 | ✅ 文件选择器 | 仅 yml/yaml、1MB、UTF-8、重名校验、服务端先校验 | P2 |
| 配置指纹 | `configSha256` | ✅ | ✅ | 任务详情展示；编辑器实时对比最近部署配置 | P2 |
| 部署后服务状态 | `services[{name,state,health}]` | ✅ | ✅ | 区分命令成功/容器运行/应用健康 | P2 |
| YAML 编辑器 | — | ✅ 高亮/撤销/片段/格式化 | ✅ 高亮/撤销/片段/格式化 | 撤销/重做按输入间隔合并快照 | P2 |
| 片段/格式化 | — | ✅ | ✅ | 服务模板/挂载/端口/环境片段 + 格式化 | P2 |
| 部署影响分析 | — | ✅ 拉取策略/指纹/服务状态 | ✅ | 执行确认区分拉取策略，展示已保存内容指纹并提示未保存修改 | P2 |

### 2.7 MCP

| 能力 | 服务端 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- | --- |
| 读取配置 | `GET /api/mcp/config` | ✅ | ✅ | 服务端 v2.4.1+ | P1 |
| 保存开关/密钥 | `POST /api/mcp/config` | ✅ | ✅ | 热生效 | P1 |
| 端点展示/复制 | — | ✅ | ✅ | `/mcp` | P1 |
| 密钥显隐 | — | ✅ | ✅ | 空值保留现状 | P2 |
| 版本过低提示 | — | ✅ | ✅ | 提示升级服务端 | P2 |

### 2.8 用户、通知、Widget 与系统集成

| 能力 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- |
| 用户列表/增删改 | ✅ | ✅ 服务器配置管理 | 已支持新增/编辑/删除/切换 | P0 |
| 头像选择/导入/缓存 | ✅ | ✅ 相册选择并本地持久化 | 配置导出携带 logoPath | P2 |
| 配置导出（不含密钥） | ✅ | ✅ 文件/剪贴板 JSON | 与 Swift 格式兼容，插件不可用时回退剪贴板 | P2 |
| 配置导入/合并 | ✅ | ✅ 文件/剪贴板 JSON | 按 host 合并，保留已有密钥 | P2 |
| 本地通知 | ✅ | ✅ | 更新与 Compose 结果通知，可开关 | P2 |
| Widget | ✅ iOS WidgetKit | ✅ Android + iOS | 两端均使用脱敏服务器名、容器状态与数据时间 | P3 |
| 服务器脱敏展示 | ✅ | ✅ | Widget 服务器名按 host 分段脱敏 | P3 |
| 截图/文档选择 | ✅ | ✅ | Compose 从本地文件导入 | P3 |
| 深色模式 | ✅ | ✅ | 跟随系统/浅色/深色持久化，启动恢复 | P2 |
| App 图标切换 | ❌ | ✅ | Flutter 已有 iOS MethodChannel | 保留 |
| 崩溃监控 | ✅ Bugly | ✅ 本地日志 + Bugly | 同意隐私政策后初始化远程上报；未同意前仅本地留存 | P3 |

### 2.9 工程与质量

| 能力 | Swift | Flutter | 说明 | 优先级 |
| --- | --- | --- | --- | --- |
| 单元/契约测试 | ✅ 11 个测试文件 | ✅ 25 个测试文件、104 项 | 仍缺 UI/集成回归 | P0 |
| 网络日志脱敏 | ✅ 白名单 | ✅ 白名单 | 不输出请求/响应体、查询和请求头 | P0 |
| 状态持久化 | ✅ SwiftData | ✅ Hive | 服务器、凭据、任务、关注/忽略、主题均已持久化 | P0 |
| API 契约 | ✅ 文档+验收 | ✅ 共享 fixtures + 端点/模型回归 | server 为事实源，Flutter 持只读副本 | P0 |
| CI | Xcode 工程 + web-resource | Android release + web-resource | Flutter CI 已对齐 3.38.2 | P0 |
| 版本管理 | 2.10.0 (116) | 2.10.0+10002 | 用户可见版本已对齐，build number 独立演进 | P1 |
| 本地化 | 中文为主 | 中文为主 | 均未完整 i18n | P3 |
| 无障碍 | SwiftUI 原生 | ✅ 核心语义 | 统计卡/快速操作/资源指标可读屏，图标控件有语义名称 | P3 |

## 3. API 端点覆盖矩阵

服务端路由以 `internal/handler/routes.go` 为准。

| 方法 | 路径 | Swift | Flutter | 备注 |
| --- | --- | --- | --- | --- |
| POST | `/api/auth` | ✅ | ✅ | 表单 `secretKey` |
| GET | `/api/containers` | ✅ | ✅ | 注意：该接口业务 `code` 为 0，不是 200 |
| GET | `/api/container/stats` | ✅ | ✅ | v2.2.0+ |
| GET | `/api/container/updates` | ❌ | ✅ | 最近 50 条更新记录 |
| GET | `/api/container/:id/logs` | ✅ | ✅ | tail/timestamps |
| POST | `/api/container/:id/start` | ✅ | ✅ | — |
| POST | `/api/container/:id/stop` | ✅ | ✅ | — |
| POST | `/api/container/:id/restart` | ✅ | ✅ | — |
| POST | `/api/container/:id/rename` | ✅ | ✅ | query `newName` |
| POST | `/api/container/:id/update` | ✅ | ✅ | 表单 |
| POST | `/api/container/:id/update/cancel` | ✅ | ✅ | v2.3.0+ |
| GET | `/api/container/backup` | ✅ | ✅ | — |
| GET | `/api/container/backup2compose` | ✅ | ✅ | — |
| GET | `/api/container/listBackups` | ✅ | ✅ | — |
| POST | `/api/container/backups/restore` | ✅ | ✅ | 新 JSON body 优先，旧路径回退 |
| DELETE | `/api/container/backups` | ✅ | ✅ | query `filename` |
| GET | `/api/images` | ✅ | ✅ | — |
| DELETE | `/api/image/:id` | ✅ | ✅ | query `force` |
| GET | `/api/compose/files` | ✅ | ✅ | — |
| GET | `/api/compose/file` | ✅ | ✅ | — |
| PUT | `/api/compose/file` | ✅ | ✅ | — |
| DELETE | `/api/compose/file` | ✅ | ✅ | — |
| POST | `/api/compose/validate` | ✅ | ✅ | — |
| GET | `/api/compose/versions` | ✅ | ✅ | — |
| POST | `/api/compose/rollback` | ✅ | ✅ | — |
| GET | `/api/compose/trash` | ✅ | ✅ | — |
| POST | `/api/compose/restore` | ✅ | ✅ | — |
| POST | `/api/compose/deploy` | ✅ | ✅ | — |
| GET | `/api/compose/job` | ✅ | ✅ | — |
| GET | `/api/compose/history` | ✅ | ✅ | — |
| GET | `/api/mcp/config` | ✅ | ✅ | v2.4.1+ |
| POST | `/api/mcp/config` | ✅ | ✅ | 热生效 |
| GET | `/api/version` | ✅ | ✅ | Flutter 固定 `type=local` |
| PUT | `/api/program` | ❌ | ❌ | 客户端未接 |
| GET | `/api/progress/:taskid` | ✅ | ✅ | — |
| GET | `/api/release/repos` | ❌ | ❌ | Web 使用 |
| POST | `/api/release/repos` | ❌ | ❌ | Web 使用 |
| DELETE | `/api/release/repos` | ❌ | ❌ | Web 使用 |
| POST | `/api/release/check` | ❌ | ❌ | Web 使用 |
| POST | `/api/icons` | ❌ | ❌ | Web 使用 |
| GET | `/api/icons` | ❌ | ❌ | Web 使用 |
| POST | `/mcp` | — | — | MCP 协议端点，客户端只配置不调用 |

## 4. 行为与状态模型差异

### 4.1 任务生命周期

Swift：

- `ComposeTaskCoordinator` 是服务器级、前台观察型协调器。
- 提交前必须已加载历史；同文件有活动/待确认任务时禁止提交。
- 提交响应丢失时进入 `submission_unknown`，提示“先刷新历史，不自动重发”。
- `not_found`、`interrupted`、`done:true` 但无结果都保留“结果待确认”。
- 轮询仅在页面观察时运行；退避 1s/15s/30s，不伪造进度。
- 容器更新任务用 SwiftData 持久化，App 重启后可恢复。

Flutter：

- `DcController.getTasksProgress()` 是 1 秒内存定时器，`updateTasks` 只在内存。
- App 重启后任务丢失；页面退出不影响定时器，但没有服务器级对账。
- 没有 `submission_unknown`、`not_found`、`interrupted` 的统一展示。
- 更新进度 `percentage` 单调递增检查存在，但没有服务端历史恢复。

结论：Flutter 必须新增 `TaskCoordinator` + 本地任务表，不能继续把任务状态放在页面/控制器内存。

### 4.2 错误语义

| 场景 | Swift | Flutter |
| --- | --- | --- |
| 网络超时 | 友好文案 | `Exception` 字符串 |
| 404/旧路由 | `routeNotSupported` 回退 | 直接失败 |
| 业务 `code != 200` | 按调用点处理 | 部分接口检查，部分只看 HTTP |
| 提交响应丢失 | 结果未知，不重发 | 无保护 |
| Token 失效 | 清理会话 | 清理 Hive，无统一跳转 |

Flutter 需要统一 `ApiError` 分类：`network / timeout / unauthorized / business / decode / unsupported`，页面只做展示映射。

### 4.3 数据新鲜度

Swift 的 `DockerController` 暴露 `lastSuccessfulAt`、`lastErrorMessage`；读取失败保留旧数据并标明过期。Flutter 没有这层状态，失败时可能把空列表当成真实结果。实现时必须把“最后成功时间/错误/是否过期”作为列表状态的一部分。

### 4.4 多服务器身份

Swift `User`：

- `serverID: UUID` 稳定身份；编辑地址不变。
- `identityKey` 优先 `sid:<uuid>`，旧数据回落 `srv:<address>`。
- 缓存、关注、忽略按服务器隔离；Widget 展示当前激活服务器。

Flutter `DcConfig`：

- 只有 `host` / `securityKey`，没有 ID。
- 单配置，无法切换服务器。
- Hive key 固定为 `dc_config_key` / `dc_config_value`。

迁移要求：新增 `serverId`、`displayName`、`lastUsedAt`，保留旧 key 的读取兼容；首次启动为旧配置生成 UUID 并回写。

### 4.5 安全边界

Flutter 当前问题：

- `Dio` 的 `LogInterceptor(requestBody: true, responseBody: true)` 输出完整请求/响应。
- `coreRequest` 直接 `log.d('response: $response')`。
- 备份/进度响应也打印完整对象。
- `securityKey` 存在 Hive 明文。

Swift 第一阶段已经做了网络日志白名单。Flutter 必须至少做到：

- 只记录方法、路径模板、状态码、耗时、响应字节数、稳定错误分类。
- 不记录 query、header、body、响应正文、Compose 内容、日志内容。
- Debug/Release 同一边界。
- 凭据迁移到 `flutter_secure_storage`，Hive 只存非敏感元数据。

## 5. 工程与发布差异

| 项目 | Swift | Flutter | 行动 |
| --- | --- | --- | --- |
| 语言/框架 | Swift 5 + SwiftUI + Moya + SwiftData | Dart 3 + GetX + Dio + Hive | 保持 Flutter 技术栈，不做大重写 |
| 最低系统 | iOS 17 | iOS 15 / Android minSdk | 按现有基线 |
| 工程生成 | XcodeGen `project.yml` | 标准 Flutter 工程 | — |
| 测试 | 11 个测试文件 | 104 项 Flutter 测试 | 继续补平台级回归 |
| CI | Xcode 构建 + web-resource | Android release 已对齐 3.38.2 | 远端构建实测 |
| Bundle ID | 生产配置 | iOS `com.dongs.dockercopilot`；Android `com.example.docker_copilot_app` | Android 上架前必须改 |
| 版本 | 2.10.0 (116) | 2.10.0+10002 | 用户可见版本已对齐 |
| 崩溃监控 | Bugly | 本地日志 + Bugly | 同意后初始化，未同意前关闭 |

## 6. 优先级与实施计划

### P0：安全与正确性（1–2 周）

1. 网络日志脱敏，移除请求/响应体输出。
2. 统一 `ApiError`，区分网络/超时/401/业务/解码/不支持。
3. 新增稳定服务器身份与多服务器存储 schema，兼容旧 Hive 数据。
4. 建立测试底座：`flutter_test` + 固定 JSON fixtures；先覆盖 API 解码、错误映射、服务器身份迁移。
5. CI Flutter 版本对齐 `.fvmrc`；`flutter analyze` 纳入门禁。
6. 评估并修复 Android `applicationId`（需确认签名/上架影响）。

退出标准：日志中不出现密钥/token/body；旧配置可迁移；核心解码测试通过；CI 可重复构建。

### P1：容器与 Compose 只读闭环（3–4 周）

1. 容器模型补齐 `usingImageIsID`、`composeProject`、`composeService`。
2. 资源指标页：CPU/内存/网络/磁盘/进程，5 秒刷新。
3. 容器日志页：tail、时间戳、搜索、级别过滤、复制/导出。
4. 更新中断 + 更新记录 + 冷启动恢复。
5. Compose 文件列表、读取、执行历史、任务查询；先不做编辑。
6. 服务器级 `TaskCoordinator` 骨架，复用 Swift 的状态语义。

退出标准：能在一个真实服务器上完成“看日志 → 中断更新 → 查看 Compose 历史”的闭环；断网/重进页面不误判失败。

### P2：Compose 完整能力（3–4 周）

1. 新建/保存/校验/删除/回收站/恢复。
2. 版本历史/回滚。
3. 部署动作 deploy/up/down/restart/pull。
4. 编辑器：语法高亮、撤销、片段、格式化。
5. 配置指纹 `configSha256`、部署后 `services` 状态、影响分析。
6. 与 Swift 共用契约测试样本。

退出标准：与 Swift 的 Compose 验收矩阵逐项对齐；提交未知、重复提交、`not_found`、`interrupted` 行为一致。

### P3：多服务器、MCP、通知（2–3 周）

1. 服务器列表/新增/编辑/删除/切换。
2. 按服务器隔离容器、关注、忽略、任务、缓存。
3. MCP 配置页（开关/密钥/端点/复制/版本提示）。
4. 本地通知：更新完成/失败、部署完成/失败。

退出标准：两台服务器同名容器/同名 Compose 文件不串数据；MCP 保存热生效。

### P4：Widget、体验与发布（2–3 周）

1. [已完成] Android App Widget + iOS WidgetKit（通过原生通道）。
2. [已完成] 深色模式、数据新鲜度与主要错误态统一。
3. [已完成] 无障碍专项；[待做] 本地化专项。
4. [待做] 真机归档、签名、隐私清单、上架材料。

总工期：单人 12–16 周；两人并行 7–9 周。若只做 P0–P2 的“可信可用版”，6–8 周。

## 7. 目标架构（Flutter）

保留 GetX + Dio，不重写状态管理。新增分层：

```text
lib/
├── core/
│   ├── api/            # ApiClient, endpoints, interceptors
│   ├── error/          # ApiError, error mapper
│   ├── session/        # ServerIdentity, SessionStore
│   ├── tasks/          # TaskCoordinator, TaskStore
│   └── diagnostics/    # 脱敏日志
├── domain/
│   ├── models/         # freezed DTO：container/stats/logs/compose/mcp
│   └── services/       # container/compose/mcp repositories
├── features/
│   ├── dashboard/
│   ├── containers/
│   ├── images/
│   ├── backups/
│   ├── compose/
│   ├── mcp/
│   └── servers/
├── shared/
│   ├── widgets/
│   ├── theme/
│   └── l10n/
└── main.dart
```

关键约束：

- 页面不直接持有 Dio；只调用 repository。
- 任务状态由 `TaskCoordinator` 拥有，页面只观察。
- 所有服务器数据键都带 `serverId`。
- 所有时间字段保留 RFC3339 原文，展示层再格式化。
- 所有可选字段用 `decodeIfPresent` 等价逻辑，旧服务端缺字段不能导致整页失败。
- Logo 映射优先消费服务端 `share-logos.json`，本地只做兜底，避免 Swift/Flutter 两份映射继续漂移。

## 8. 契约与防漂移机制

1. 在 server 仓库建立 `docs/contracts/`：
   - `endpoints.md`：方法/路径/参数/响应。
   - `compose-lifecycle.md`：复制 Swift 的契约文档并作为唯一事实源。
   - `fixtures/*.json`：成功、空列表、旧字段缺失、`not_found`、`interrupted`、提交未知等样本。
2. Flutter 测试直接读取 fixtures；Swift 测试也引用同一份样本（可复制或子模块）。
3. `docs/parity-matrix.json` 记录三端能力状态；CI 检查 Flutter 标记为 `done` 的项是否有对应测试。
4. 每个版本发布前跑 parity checklist：P0/P1 项必须全绿，P2 项允许有明确缺口但必须记录。

## 9. 验收清单

### P0

- [x] 日志中不出现 `secretKey`、JWT、请求体、响应体、Compose 内容。
- [x] 401/403/超时/解码失败/业务错误有统一分类和用户文案。
- [x] 旧 Hive 单服务器配置可迁移为带 `serverId` 的多服务器结构。
- [x] `flutter analyze` 无 error（仅剩既有 info/warning）。
- [x] 25 个测试文件、104 项测试通过（模型/端点/协调器/规范化/降级/契约）。
- [x] CI 配置使用 3.38.2；本地 debug APK 构建成功（远端 CI 待实测）。
- [x] iOS 模拟器构建成功（`flutter build ios --simulator --no-codesign`）。
- [x] 服务器密钥迁移到系统安全存储，旧 Hive 明文自动迁移；无插件平台回退并记录在文档。

### P1

- [x] 容器列表显示 `usingImageIsID` 降级提示。
- [x] 容器筛选/排序/关注/忽略可用。
- [x] 容器详情显示 CPU/内存/网络/磁盘/进程。
- [x] 容器日志支持 tail/时间戳/搜索/过滤/复制。
- [x] 更新可在拉取阶段中断。
- [x] 服务器更新记录可查看并触发中断。
- [x] App 重启后能恢复更新任务。
- [x] Compose 文件列表/读取/执行历史/任务查询可用。
- [x] 服务器级任务协调器支持历史恢复、防重复提交、提交未知不重发。
- [x] 断网重进不把“查询失败”显示成“执行失败”；失败保留旧数据并显示数据时间。

### P2

- [x] Compose 新建/保存/校验/删除/回收站/恢复可用。
- [x] 版本历史/回滚可用。
- [x] deploy/up/down/restart/pull 可用。
- [x] 提交未知不自动重发；重复提交被阻止。
- [x] `configSha256` 与 `services` 展示正确。
- [x] 编辑器语法高亮（片段/格式化已完成）。
- [x] 编辑器撤销/重做、部署指纹提示、本地文件导入可用。
- [x] 深色模式可在跟随系统/浅色/深色间切换并持久化。

### P3/P4

- [x] 多服务器切换不串数据。
- [x] MCP 配置热生效。
- [x] 服务器头像可选择并持久化。
- [x] 本地通知可用。
- [x] Android Widget 展示脱敏服务器、容器数与数据时间，Provider 已在模拟器注册。
- [x] iOS WidgetKit 扩展已嵌入，模拟器 systemSmall/systemMedium 占位渲染成功；真机 App Group 授权待签名验证。
- [x] 远程崩溃上报：同意隐私政策后初始化 Bugly，原生崩溃与 Flutter 未处理异常均可上报。
- [x] 隐私政策/合规页与首次连接同意。

## 10. 风险与待决策

| 风险 | 影响 | 缓解 |
| --- | --- | --- |
| Swift/Flutter 都上 iOS | 永久双倍维护 | 先定平台分工；建议 Swift 暂任 iOS 旗舰，Flutter 主攻 Android/OHOS，共用契约 |
| Compose 编辑器复杂 | 工期与体验风险 | 先只读闭环，再选型（flutter_code_editor / 自建）；不阻塞 P1 |
| 旧服务端兼容 | 用户升级滞后 | 明确最低服务端版本；关键接口做 fallback |
| 多服务器迁移 | 数据丢失/串数据 | 版本化迁移 + 旧数据样本测试 |
| Widget/通知平台差异 | iOS/Android 双实现 | 作为 P4 独立轨道，不阻塞核心 parity |
| 双端功能继续分叉 | 刚对齐又落后 | parity manifest + 契约 fixtures + 发布门禁 |

### 待决策

1. iOS 是否长期同时发布 Swift 与 Flutter？如果否，需要明确谁是旗舰。
2. Flutter 的最低服务端版本是 2.5.0，还是继续支持 2.1–2.4（需要 fallback）？
3. Widget 是否为首发必需项？如果不是，放到 P4 之后。
4. Android `applicationId` 是否已有正式包名？当前是 `com.example.docker_copilot_app`。

## 11. 参考实现索引

### Swift

- `docker_copilot_app_swift/API/API.swift`：端点、方法、参数编码。
- `docker_copilot_app_swift/DockerResp.swift`：DTO，含可选字段兼容。
- `docker_copilot_app_swift/DockerController.swift`：认证、容器、统计、Compose、MCP、备份。
- `docker_copilot_app_swift/Container/ComposeTaskCoordinator.swift`：任务状态机。
- `docker_copilot_app_swift/Container/ComposeEditScreen.swift`：编辑器与部署交互。
- `docker_copilot_app_swift/Container/ComposeHistoryScreen.swift`：历史/结果/服务状态。
- `docker_copilot_app_swift/User/User.swift`：稳定服务器身份。
- `docker_copilot_app_swift/User/UserManager.swift`：多服务器登录/删除。
- `docker_copilot_app_swift/Utils/NotificationUtil.swift`：本地通知。
- `docker_copilot_app_swift/Utils/WidgetSnapshotPublisher.swift`：Widget 快照。

### Flutter

- `lib/controller/dc_service.dart`：当前 API 子集与敏感日志。
- `lib/controller/dc_controller.dart`：内存任务轮询、单服务器配置。
- `lib/model/dc_config.dart`：单服务器模型。
- `lib/model/dc_container_list_model.dart`：缺 `usingImageIsID` / compose 字段。
- `lib/view/dc_container_detail_screen.dart`：容器操作与更新表单。
- `lib/view/dc_main_screen.dart`：仪表盘。
- `lib/view/dc_config_screen.dart`：单服务器设置。

### Server

- `internal/handler/routes.go`：路由事实源。
- `internal/utiles/composefile/executor.go`：Compose 执行器。
- `internal/utiles/composefile/store.go`：文件/备份/回收站/版本。
- `internal/mcp/`：MCP 协议与配置。
- `dockercopilot.api`：goctl API 定义（部分旧字段，需与 routes 对照）。

