//
//  ContainerResult.swift
//  UpListExtension
//
//  Created by sama 刘 on 2025/1/13.
//

import Foundation
import AppIntents

struct Response<T: Codable>: Codable {
	let code: Int
	let msg: String
	let data: T
}

struct DcContainerResult: Codable, Identifiable {
	let id: String

	let status: String

	let name: String

	let haveUpdate: Bool
}
//
//struct DcContainerQuery: EntityQuery {
//	// Provide the list of options you want to show the user, when they select the Entity in the shortcut. You probably want to show all items you have from your array.
//	func suggestedEntities() async throws -> [DcContainerResult] {
//		try await AppDataProvider.shared.fetchContainerData().value
//	}
//
//	// Find Entity by id to bridge the Shortcuts Entity to your App
//	func entities(for identifiers: [UUID]) async throws -> [DcContainerResult] {
//		return []
//	}
//}
//
extension DcContainerResult {
	static let defaultContainers: [DcContainerResult] = [
		DcContainerResult(id: "1", status: "active", name: "Default Container 1", haveUpdate: false),
		DcContainerResult(id: "2", status: "inactive", name: "Default Container 2", haveUpdate: true)
	]
}
