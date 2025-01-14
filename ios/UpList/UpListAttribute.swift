//
//  UpListAttribute.swift
//  UpListExtension
//
//  Created by sama 刘 on 2025/1/14.
//

import Foundation
import ActivityKit
struct UpListAttributes: ActivityAttributes {
	public struct ContentState: Codable, Hashable {
		// Dynamic stateful properties about your activity go here!
		var content: String
		var progress: Double
		var isDone: Bool
		var name: String
	}

	// Fixed non-changing properties about your activity go here!
	var name: String
}
