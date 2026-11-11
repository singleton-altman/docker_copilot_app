import SwiftUI
import WidgetKit

private let widgetAppGroup = "group.com.dongs.dockercopilot"
private let widgetSnapshotKey = "widgetSnapshotJSON"
private let widgetKind = "DockerCopilotWidget"

struct DockerWidgetSnapshot: Codable {
    var serverName: String
    var serverVersion: String
    var containerCount: Int
    var runningCount: Int
    var updateCount: Int
    var updatedAt: Int64
    var lastSuccessfulAt: Int64?
    var isReachable: Bool
    var errorMessage: String?
}

private enum SnapshotStore {
    static func load() -> DockerWidgetSnapshot? {
        guard
            let json = UserDefaults(suiteName: widgetAppGroup)?
                .string(forKey: widgetSnapshotKey),
            let data = json.data(using: .utf8)
        else {
            return nil
        }
        return try? JSONDecoder().decode(DockerWidgetSnapshot.self, from: data)
    }
}

struct DockerWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: DockerWidgetSnapshot?
}

struct DockerWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> DockerWidgetEntry {
        DockerWidgetEntry(date: Date(), snapshot: nil)
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (DockerWidgetEntry) -> Void
    ) {
        completion(DockerWidgetEntry(date: Date(), snapshot: SnapshotStore.load()))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<DockerWidgetEntry>) -> Void
    ) {
        let entry = DockerWidgetEntry(date: Date(), snapshot: SnapshotStore.load())
        completion(
            Timeline(
                entries: [entry],
                policy: .after(Date().addingTimeInterval(60 * 60))
            )
        )
    }
}

struct DockerWidgetEntryView: View {
    let entry: DockerWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 5) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.blue)
                Text(entry.snapshot?.serverName ?? "打开 App 同步")
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
                if let snapshot = entry.snapshot, !snapshot.isReachable {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.orange)
                }
            }

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(entry.snapshot?.containerCount ?? 0)")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("容器")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if let snapshot = entry.snapshot {
                    Text(
                        snapshot.updateCount > 0
                            ? "\(snapshot.updateCount) 待更新"
                            : "全部最新"
                    )
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(
                        snapshot.updateCount > 0 ? Color.orange : Color.green
                    )
                }
            }

            Text(
                entry.snapshot.map { snapshot in
                    "\(snapshot.runningCount) 运行中 · \(footer(snapshot))"
                } ?? "连接服务器后自动同步"
            )
            .font(.system(size: 11))
            .foregroundStyle(
                entry.snapshot?.isReachable == false
                    ? Color.orange.opacity(0.9)
                    : Color.secondary
            )
            .lineLimit(1)
        }
        .padding(14)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.09, green: 0.10, blue: 0.14),
                    Color(red: 0.05, green: 0.06, blue: 0.09),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .colorScheme(.dark)
    }

    private func footer(_ snapshot: DockerWidgetSnapshot) -> String {
        if snapshot.isReachable {
            return "更新于 \(format(snapshot.updatedAt))"
        }
        let error = snapshot.errorMessage ?? "连接失败"
        guard let last = snapshot.lastSuccessfulAt, last > 0 else {
            return error
        }
        return "\(error) · 数据 \(format(last))"
    }

    private func format(_ millis: Int64) -> String {
        guard millis > 0 else { return "未知" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(
            from: Date(timeIntervalSince1970: TimeInterval(millis) / 1000)
        )
    }
}

@main
struct DockerCopilotWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: widgetKind, provider: DockerWidgetProvider()) {
            entry in
            DockerWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Docker Copilot")
        .description("查看容器数量、运行状态和待更新数量。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
