//
//  ConfigurationModel.swift
//  Vimari Extension
//
//  Created by Daniel Mendez on 12/15/19.
//  Copyright © 2019 net.televator. All rights reserved.
//

protocol ConfigurationModelProtocol: AnyObject {
    var isEnabled: Bool { get set }
    var disabledSites: [String] { get set }
    func editConfigFile() throws
    func resetConfigFile() throws
    func getDefaultSettings() throws -> [String: Any]
    func getUserSettings() throws -> [String : Any]
}

import Foundation
import SafariServices

class ConfigurationModel: ConfigurationModelProtocol {
    
    private enum Constant {
        static let settingsFileName = "defaultSettings"
        static let userSettingsFileName = "userSettings"
        static let defaultEditor = "TextEdit"
        static let disabledKey = "disabled"
        static let disabledSitesKey = "disabledSites"
    }

    // Kept out of the settings file, rewriting that would lose the user's formatting.
    var isEnabled: Bool {
        get { !UserDefaults.standard.bool(forKey: Constant.disabledKey) }
        set { UserDefaults.standard.set(!newValue, forKey: Constant.disabledKey) }
    }

    var disabledSites: [String] {
        get { UserDefaults.standard.stringArray(forKey: Constant.disabledSitesKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: Constant.disabledSitesKey) }
    }

    let userSettingsUrl: URL = FileManager.documentDirectoryURL
        .appendingPathComponent(Constant.userSettingsFileName)
        .appendingPathExtension("json")
    
    func editConfigFile() throws {
        let settingsFilePath = try findOrCreateUserSettings()
        NSWorkspace.shared.openFile(
            settingsFilePath,
            withApplication: Constant.defaultEditor
        )
    }
    
    func resetConfigFile() throws {
        let settingsFilePath = try overwriteUserSettings()
        NSWorkspace.shared.openFile(
            settingsFilePath,
            withApplication: Constant.defaultEditor
        )
    }
    
    func getDefaultSettings() throws -> [String : Any] {
        return try loadSettings(fromFile: Constant.settingsFileName)
    }
    
    func getUserSettings() throws -> [String : Any] {
        let userFilePath = try findOrCreateUserSettings()
        let urlSettingsFile = URL(fileURLWithPath: userFilePath)
        let settingsData = try Data(contentsOf: urlSettingsFile)
        return try settingsData.toJSONObject()
    }
    
    private func loadSettings(fromFile file: String) throws -> [String : Any] {
        let settingsData = try Bundle.main.getJSONData(from: file)
        return try settingsData.toJSONObject()
    }
    
    private func findOrCreateUserSettings() throws -> String {
        let url = userSettingsUrl
        let urlString = url.path
        if FileManager.default.fileExists(atPath: urlString) {
            return urlString
        }
        let data = try Bundle.main.getJSONData(from: Constant.settingsFileName)
        try data.write(to: url)
        return urlString
    }
    
    private func overwriteUserSettings() throws -> String {
        let url = userSettingsUrl
        let urlString = userSettingsUrl.path
        let data = try Bundle.main.getJSONData(from: Constant.settingsFileName)
        try data.write(to: url)
        return urlString
    }
}

enum DataError: Error {
    case unableToParse
    case notFound
}

private extension Data {
    func toJSONObject() throws -> [String: Any] {
        let serialized = try JSONSerialization.jsonObject(with: self, options: [])
        guard let result = serialized as? [String: Any] else {
            throw DataError.unableToParse
        }
        return result
    }
}

private extension Bundle {
    func getJSONPath(for file: String) throws -> String {
        guard let result = self.path(forResource: file, ofType: ".json") else {
            throw DataError.notFound
        }
        return result
    }
    
    func getJSONData(from file: String) throws -> Data {
        let settingsPath = try self.getJSONPath(for: file)
        let urlSettingsFile = URL(fileURLWithPath: settingsPath)
        return try Data(contentsOf: urlSettingsFile)
    }
}

private extension FileManager {
    static var documentDirectoryURL: URL {
        let documentDirectoryURL = try! FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
        return documentDirectoryURL
    }
}
