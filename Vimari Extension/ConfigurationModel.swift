//
//  ConfigurationModel.swift
//  Vimari Extension
//
//  Created by Daniel Mendez on 12/15/19.
//  Copyright © 2019 net.televator. All rights reserved.
//

import Foundation
import SafariServices

struct ConfigurationModel {
    private let userSettingsURL: URL
    private let defaultsURL: URL?

    init(
        userSettingsURL: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("userSettings.json"),
        defaultsURL: URL? = Bundle.main.url(forResource: "defaultSettings", withExtension: "json")
    ) {
        self.userSettingsURL = userSettingsURL
        self.defaultsURL = defaultsURL
    }

    func editConfigFile() throws {
        try createIfMissing()
        NSWorkspace.shared.openFile(userSettingsURL.path, withApplication: "TextEdit")
    }

    func resetConfigFile() throws {
        try defaultData().write(to: userSettingsURL, options: .atomic)
        try editConfigFile()
    }

    private func defaultData() throws -> Data {
        guard let url = defaultsURL else { throw CocoaError(.fileNoSuchFile) }
        return try Data(contentsOf: url)
    }

    private func createIfMissing() throws {
        guard !FileManager.default.fileExists(atPath: userSettingsURL.path) else { return }
        try FileManager.default.createDirectory(at: userSettingsURL.deletingLastPathComponent(),
                                               withIntermediateDirectories: true)
        try defaultData().write(to: userSettingsURL, options: .withoutOverwriting)
    }

    func load() throws -> Settings {
        guard let defaults = try JSONSerialization.jsonObject(with: defaultData()) as? [String: Any] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        var settings = Settings(values: defaults)
        do {
            try createIfMissing()
            let data = try Data(contentsOf: userSettingsURL)
            settings.apply(data)
        } catch {
            settings.notices.insert("Could not read userSettings.json. Check the file permissions. Vimari is using defaults.")
        }
        return settings
    }
}

struct Settings {
    var values: [String: Any]
    // Only include known setting names and diagnostics. These messages can be shown in the containing app.
    fileprivate var notices: Set<String> = []
    fileprivate var invalidValues: [String] = []

    var problems: [String] { invalidValues + notices.sorted() }

    var problemMessage: String {
        let visible = problems.prefix(3)
        let details = visible.joined(separator: "\n\n")
        guard !invalidValues.isEmpty else { return details }
        if visible.count == 1 {
            return details + " Vimari is using its default."
        }
        return "Vimari is using defaults for invalid settings.\n\n" + details
    }

    mutating func apply(_ data: Data) {
        let object: Any
        do {
            object = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)
        } catch {
            let index = (error as NSError).userInfo["NSJSONSerializationErrorIndex"] as? Int
            let location = index.map { " near line \(data.prefix(max(0, $0)).filter { $0 == 10 }.count + 1)" } ?? ""
            notices.insert("Invalid JSON\(location). Check straight double quotes, commas, and braces. Vimari is using defaults.")
            return
        }
        guard let overrides = object as? [String: Any] else {
            notices.insert("Put your settings inside a JSON object { }. Vimari is using defaults.")
            return
        }
        for (key, value) in overrides.sorted(by: { $0.key < $1.key }) {
            guard let fallback = values[key] else {
                notices.insert("Unknown setting. Check the names against defaultSettings.json.")
                continue
            }
            if key == "bindings" {
                applyBindings(value)
            } else if let expected = Self.validationError(key, value, fallback) {
                invalidValues.append("\(key) needs \(expected).")
            } else {
                values[key] = value
            }
        }
    }

    private static let modifiers: Set<String> = ["shift", "ctrl", "alt", "option", "meta", "command", "mod"]

    private static func validationError(_ key: String, _ value: Any, _ fallback: Any) -> String? {
        if let number = fallback as? NSNumber {
            // Swift bridges both JSON booleans and numbers to NSNumber, including 0 and 1.
            let boolean = CFGetTypeID(number) == CFBooleanGetTypeID()
            let expected = boolean ? "true or false" : "a positive number"
            guard let input = value as? NSNumber,
                  CFGetTypeID(input) == CFGetTypeID(number),
                  boolean || (input.doubleValue.isFinite && input.doubleValue > 0) else { return expected }
            return nil
        }
        guard let text = value as? String else { return "a string" }
        switch key {
        case "linkHintCharacters":
            let characters = Set(text)
            if characters.count < 2 || characters.count != text.count || text.contains(where: { $0.isWhitespace }) {
                return "at least two distinct characters without spaces or repeats"
            }
        case "modifier":
            if !text.isEmpty && !text.components(separatedBy: "+").allSatisfy(modifiers.contains) {
                return "a modifier such as ctrl or shift, or an empty string"
            }
        case "openTabUrl":
            if !text.isEmpty {
                guard let url = URL(string: text), let scheme = url.scheme else {
                    return "a full URL such as https://example.com/ or an empty string"
                }
                if ["http", "https"].contains(scheme.lowercased()) && (url.host ?? "").isEmpty {
                    return "a website address after \(scheme.lowercased())://"
                }
            }
        default:
            break
        }
        return nil
    }

    private mutating func applyBindings(_ value: Any) {
        guard let overrides = value as? [String: Any], var bindings = values["bindings"] as? [String: Any] else {
            invalidValues.append("bindings needs a JSON object mapping commands to shortcuts.")
            return
        }
        var claimed = Set<String>()
        var customized = Set<String>()
        for (action, value) in overrides.sorted(by: { $0.key < $1.key }) {
            guard bindings[action] != nil else {
                notices.insert("Unknown command in bindings. Check the names against defaultSettings.json.")
                continue
            }
            // Older files may already use an empty string to disable a command.
            if value as? String == "" {
                bindings[action] = [String]()
                continue
            }
            let shortcuts = (value as? String).map { [$0] } ?? (value as? [String])
            guard let keys = shortcuts, keys.allSatisfy(Self.validShortcut) else {
                invalidValues.append("bindings.\(action) needs a shortcut string, an array of shortcuts, or [] to unbind.")
                continue
            }
            bindings[action] = value
            claimed.formUnion(keys)
            customized.insert(action)
        }
        // A newly inherited shortcut must not take over a key already assigned by the user.
        for (action, shortcut) in bindings where !customized.contains(action) {
            if let key = shortcut as? String, claimed.contains(key) {
                bindings[action] = [String]()
            }
        }
        values["bindings"] = bindings
    }

    // Named keys and aliases recognized by the bundled Mousetrap.
    private static let namedKeys: Set<String> = Set([
        "backspace", "tab", "enter", "return", "capslock", "esc", "escape", "space",
        "pageup", "pagedown", "end", "home", "left", "up", "right", "down", "ins", "del", "plus"
    ] + (1...19).map { "f\($0)" }).union(modifiers)

    private static func validShortcut(_ shortcut: String) -> Bool {
        let sequence = shortcut.split(whereSeparator: { $0.isWhitespace })
        return !sequence.isEmpty && sequence.allSatisfy { chord in
            if chord == "+" { return true }
            let parts = chord.replacingOccurrences(of: "++", with: "+plus").components(separatedBy: "+")
            guard let key = parts.last, parts.dropLast().allSatisfy(modifiers.contains) else { return false }
            return key.count == 1 || namedKeys.contains(key)
        }
    }
}
