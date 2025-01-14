//
//  AppIntent.swift
//  UpList
//
//  Created by sama 刘 on 2025/1/13.
//

import WidgetKit
import AppIntents

enum AppIntentType: String, AppEnum {

	static var typeDisplayRepresentation: TypeDisplayRepresentation = "Containers"

	static var caseDisplayRepresentations: [AppIntentType : DisplayRepresentation]
		{
	return [
		.container: DisplayRepresentation(
			title: "镜像123",
			subtitle: "sub title"
		)
	]
		}
	case container
}

struct ConfigurationAppIntent: WidgetConfigurationIntent {
	static var title: LocalizedStringResource { "Configuration" }
	static var description: IntentDescription { "This is an example widget." }

	@Parameter(title: "类型", default: AppIntentType.container)
	var type: AppIntentType
}
