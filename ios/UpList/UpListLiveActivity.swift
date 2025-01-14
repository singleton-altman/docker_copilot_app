//
//  UpListLiveActivity.swift
//  UpList
//
//  Created by sama 刘 on 2025/1/13.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct UpListLiveActivity: Widget {
	var body: some WidgetConfiguration {
		ActivityConfiguration(for: UpListAttributes.self) { context in
			// Lock screen/banner UI goes here
			VStack(alignment: .leading) {
				HStack {
//					Image("logo").resizable()
//					.scaledToFit()
//					.frame(width: 30, height: 30)
//						.clipShape(Circle())
					Text("😁")

					Text(context.state.name)
						.font(.title)
				}

				Text(context.state.content)
					.foregroundColor(Color.red)
					.font(.body)

				ProgressView(value: context.state.progress/100.0
				) {
					Text(String(format: "%.2f%%", context.state.progress))
				}
				.foregroundColor(context.state.isDone == true && context.state.progress != 100 ? Color.red: Color.green)
			}.padding()
		} dynamicIsland: { context in
			DynamicIsland {
				// Expanded UI goes here.  Compose the expanded UI through
				// various regions, like leading/trailing/center/bottom
				DynamicIslandExpandedRegion(.leading) {
					Text(context.state.name)
						.font(.title)
					Text(context.state.content).font(.body)
				}
				DynamicIslandExpandedRegion(.bottom) {
					ProgressView(value: context.state.progress/100.0) {
						Text(String(format: "%.2f%%", context.state.progress))
					}
				}
			} compactLeading: {
				Text(context.state.name)
			} compactTrailing: {
				ProgressView(value: context.state.progress/100.0).progressViewStyle(.circular)
			} minimal: {
				ProgressView(value: context.state.progress/100.0).progressViewStyle(.circular)
			}
		}
	}
}
