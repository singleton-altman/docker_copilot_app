import WidgetKit
import SwiftUI

struct UpdateContainerEntry: TimelineEntry {
	let date: Date
	let data: [DcContainerResult]
}

struct UpdateContainerProvider: TimelineProvider {
	func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<UpdateContainerEntry>) -> Void) {
		AppDataProvider.shared.fetchContainerData { result in
			if let value = try? result.get() {
				let entry = UpdateContainerEntry(date: Date(), data: value)
				completion(Timeline(entries: [entry], policy: .atEnd))
			} else {
				completion(Timeline(entries: [], policy: .atEnd))
			}
		}
	}
	
	func placeholder(in context: Context) -> UpdateContainerEntry {
		return UpdateContainerEntry(date: Date(), data: DcContainerResult.defaultContainers)
	}

	func getSnapshot(in context: Context, completion: @escaping (UpdateContainerEntry) -> Void) {
		let entry = UpdateContainerEntry(date: Date(), data: AppDataProvider.shared.snapContainers ?? [])
		completion(entry)
	}

}

struct UpdateContainerWidgetEntryView : View {
	var entry: UpdateContainerProvider.Entry
	var body: some View {
		let updateItems = entry.data.filter { el in
			el.haveUpdate
		}
		if updateItems.isEmpty {
			Text(
				"没有需要更新的容器"
			)
		}
		ForEach(updateItems, id: \.id) { el in
			HStack {
				// 蓝色圆点
				Circle()
					.fill(el.status == "running" ?  Color.green : Color.red)
					.frame(width: 10, height: 10)
					.padding(.trailing, 5) // 调整与文本的间距

				// 文本
				Text(el.name)

				// 更新图标
				Spacer()
				Image(systemName: "arrow.clockwise").foregroundColor(Color.red)
			}
			.padding(1)
		}.widgetURL(URL(string: "DockerCopilot://dc/container"))
	}
}

struct UpdateContainers: Widget {
	let kind: String = "com.dc.update"

	var body: some WidgetConfiguration {
		StaticConfiguration(kind: kind, provider: UpdateContainerProvider()) { entry in
			UpdateContainerWidgetEntryView(entry: entry).containerBackground(FillShapeStyle(), for: ContainerBackgroundPlacement.widget)
		}
		.configurationDisplayName("容器更新")
		.description("This is an example widget.")
	}
}
