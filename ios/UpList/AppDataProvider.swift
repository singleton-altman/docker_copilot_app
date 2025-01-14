//
//  AppDataProvider.swift
//  UpListExtension
//
//  Created by sama 刘 on 2025/1/13.
//

import Foundation
import WidgetKit

let UserDefaultsGroup = "group.com.mediasaber.dc"

class AppDataProvider {
	static let shared = AppDataProvider()
	let sharedDefaults = UserDefaults(suiteName: UserDefaultsGroup)

	var snapContainers: [DcContainerResult]?

	var serverUrl: String {
		get {
			sharedDefaults?.string(forKey: "server") ?? ""
		}
	}

	var token: String {
		get {
			sharedDefaults?.string(forKey: "token") ?? ""
		}
	}

	func fetchContainerData(completion: @escaping (Result<[DcContainerResult], Error>) -> Void) {
		do {
			guard let url = URL(string: AppDataProvider.shared.serverUrl + "/api" + "/containers") else {
				completion(.success([]))
				return
			}

			var req = URLRequest(url: url)
			req.setValue("Bearer " + AppDataProvider.shared.token, forHTTPHeaderField: "Authorization")

			URLSession.shared.dataTask(with: req) { (data, response, error) in
				if let error = error {
					completion(.failure(error))
					return
				}

				guard let data = data else {
					completion(.success([]))
					return
				}

				do {
					let containers = try JSONDecoder().decode(Response<[DcContainerResult]>.self, from: data)
					if containers.data.isEmpty {
						// 处理空结果
					} else {
						// 存储数据或其他逻辑
					}
					completion(.success(containers.data))
				} catch {
					completion(.failure(error))
				}
			}.resume()

		} catch {
			completion(.failure(error))
		}
	}

}
