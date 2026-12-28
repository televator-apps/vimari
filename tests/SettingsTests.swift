// From the repository root, run with Xcode's command line tools:
// xcrun swiftc "Vimari Extension/ConfigurationModel.swift" tests/SettingsTests.swift -o /tmp/vimari-settings-tests && /tmp/vimari-settings-tests
import Foundation

@main
struct SettingsTests {
    static func main() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let userFile = directory.appendingPathComponent("userSettings.json")
        let defaultsFile = URL(fileURLWithPath: "Vimari Extension/json/defaultSettings.json")
        let model = ConfigurationModel(userSettingsURL: userFile, defaultsURL: defaultsFile)
        let defaultsData = try Data(contentsOf: defaultsFile)
        let defaults = try JSONSerialization.jsonObject(with: defaultsData) as! NSDictionary

        // A fresh install creates an editable file, even without an Application Support directory.
        let fresh = try model.load()
        let created = try Data(contentsOf: userFile)
        precondition(created == defaultsData && fresh.problems.isEmpty)
        precondition(fresh.problemMessage.isEmpty)
        precondition(defaults.isEqual(to: fresh.values))

        func load(_ json: String, errors: [String] = []) throws -> [String: Any] {
            let original = Data(json.utf8)
            try original.write(to: userFile)
            let settings = try model.load()
            let after = try Data(contentsOf: userFile)
            precondition(original == after, "Loading changed the user's file")
            precondition(settings.problems.count == errors.count, "Unexpected diagnostics: \(settings.problems)")
            for key in errors {
                precondition(settings.problems.contains { $0.contains(key) }, "Missing diagnostic for \(key)")
            }
            precondition(PropertyListSerialization.propertyList(settings.values, isValidFor: .binary))
            return settings.values
        }

        let empty = try load("{}")
        precondition(defaults.isEqual(to: empty))
        let partial = try load(#"{"bindings":{"reload":["r","ctrl+r"]}}"#)
        let partialBindings = partial["bindings"] as! [String: Any]
        precondition(partialBindings["reload"] as? [String] == ["r", "ctrl+r"])
        precondition(partialBindings["duplicateTab"] as? String == "y t")
        precondition(partial["scrollSize"] as? Int == defaults["scrollSize"] as? Int)

        var legacy = fresh.values
        var bindings = legacy["bindings"] as! [String: String]
        bindings["reload"] = nil
        bindings["openTab"] = nil
        bindings["duplicateTab"] = nil
        bindings["hintToggle"] = "c"
        legacy["bindings"] = bindings
        legacy["openTabUrl"] = ""
        legacy["transparentBindings"] = nil
        let oldJSON = try JSONSerialization.data(withJSONObject: legacy)
        let upgraded = try load(String(decoding: oldJSON, as: UTF8.self))
        let upgradedBindings = upgraded["bindings"] as! [String: String]
        precondition(upgradedBindings["reload"] == "r" && upgradedBindings["openTab"] == "t")
        precondition(upgradedBindings["duplicateTab"] == "y t" && upgradedBindings["hintToggle"] == "c")
        precondition(upgraded["openTabUrl"] as? String == "" && upgraded["transparentBindings"] as? Bool == true)

        let custom = try load(#"""
        {
          "smoothScroll": false, "scrollSize": 42, "openTabUrl": "https://google.com/",
          "excludedUrls": "https://youtube.com/*", "modifier": "ctrl",
          "bindings": {"goToPageTop": ["g g", "shift+k"], "reload": [], "closeTab": "d",
                       "goBack": "\\", "goForward": "|", "duplicateTab": ""}
        }
        """#)
        let customBindings = custom["bindings"] as! [String: Any]
        precondition(custom["smoothScroll"] as? Bool == false && custom["scrollSize"] as? Int == 42)
        precondition(custom["openTabUrl"] as? String == "https://google.com/")
        precondition(custom["excludedUrls"] as? String == "https://youtube.com/*")
        precondition(custom["modifier"] as? String == "ctrl")
        precondition(customBindings["goToPageTop"] as? [String] == ["g g", "shift+k"])
        precondition(customBindings["reload"] as? [String] == [])
        precondition(customBindings["duplicateTab"] as? [String] == [])
        precondition(customBindings["closeTab"] as? String == "d")
        precondition(customBindings["scrollDownHalfPage"] as? [String] == [])
        precondition(customBindings["goBack"] as? String == "\\" && customBindings["goForward"] as? String == "|")

        for json in ["{", "{\n  “openTabUrl”: “https://google.com/”\n}", #"{"scrollSize":}"#] {
            let fallback = try load(json, errors: ["Invalid JSON"])
            precondition(defaults.isEqual(to: fallback))
        }
        for json in ["[]", "null", "42"] {
            let fallback = try load(json, errors: ["JSON object"])
            precondition(defaults.isEqual(to: fallback))
        }
        let badBindings = try load(#"{"bindings":[],"scrollSize":55}"#, errors: ["bindings"])
        precondition(badBindings["scrollSize"] as? Int == 55)
        precondition(badBindings["bindings"] as? [String: String] == defaults["bindings"] as? [String: String])

        func message(for json: String) -> String {
            var settings = fresh
            settings.apply(Data(json.utf8))
            return settings.problemMessage
        }

        let bindingError = "bindings.reload needs a shortcut string, an array of shortcuts, or [] to unbind."
        let single = message(for: #"{"bindings":{"reload":false}}"#)
        precondition(single == bindingError + " Vimari is using its default.")

        let multiple = message(for: #"{"bindings":{"reload":20},"linkHintCharacters":"f","scrollSize":false}"#)
        precondition(multiple == [
            "Vimari is using defaults for invalid settings.",
            bindingError,
            "linkHintCharacters needs at least two distinct characters without spaces or repeats.",
            "scrollSize needs a positive number."
        ].joined(separator: "\n\n"))

        let unknown = message(for: #"{"unknown":true,"another":1}"#)
        precondition(unknown == "Unknown setting. Check the names against defaultSettings.json.")

        let mixed = try load(#"""
        {
          "modifier": "bad", "scrollSize": true, "smoothScroll": 1, "scrollDuration": 0,
          "linkHintCharacters": "a", "excludedUrls": null, "openTabUrl": {},
          "bindings": {"hintToggle": "c", "reload": ["r", 1], "closeTab": null, "tabBack": "ctrl+"}
        }
        """#, errors: ["modifier", "scrollSize", "smoothScroll", "scrollDuration", "linkHintCharacters",
                      "excludedUrls", "openTabUrl", "bindings.reload", "bindings.closeTab", "bindings.tabBack"])
        var expected = fresh.values
        var expectedBindings = expected["bindings"] as! [String: String]
        expectedBindings["hintToggle"] = "c"
        expected["bindings"] = expectedBindings
        precondition(NSDictionary(dictionary: expected).isEqual(to: mixed))
        let invalidURL = try load(#"{"openTabUrl":"https://"}"#, errors: ["openTabUrl"])
        precondition(defaults.isEqual(to: invalidURL))

        // An unreadable path must not be replaced by defaults.
        try FileManager.default.removeItem(at: userFile)
        try FileManager.default.createDirectory(at: userFile, withIntermediateDirectories: false)
        let unreadable = try model.load()
        precondition(defaults.isEqual(to: unreadable.values) && !unreadable.problems.isEmpty)
        let resource = try userFile.resourceValues(forKeys: [.isDirectoryKey])
        precondition(resource.isDirectory == true)
        print("Settings tests passed")
    }
}
