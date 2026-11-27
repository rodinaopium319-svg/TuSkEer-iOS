import Foundation

struct TSettings: Codable {
    var script: String = ""
    var delayMs: Int = 35            // 0...1000, same range as the Windows app
    var repeatEnabled: Bool = true
    var repeatThreshold: Int = 6     // a run of 6+ identical characters is inserted at once
    var autoSend: Bool = true        // press Return after each sentence
    var appendEnabled: Bool = false
    var appendText: String = " 🔥❤️"
    var betweenMs: Int = 500         // pause between sentences
    var trigger: String = "شغل"      // typed on this keyboard to start / pause

    static let groupId = "group.com.abdo.tuskeer"
    private static let key = "tuskeer.settings.v1"

    static func load() -> TSettings {
        let d = UserDefaults(suiteName: groupId) ?? UserDefaults.standard
        guard let data = d.data(forKey: key),
              let s = try? JSONDecoder().decode(TSettings.self, from: data) else { return TSettings() }
        return s
    }

    func save() {
        let d = UserDefaults(suiteName: TSettings.groupId) ?? UserDefaults.standard
        if let data = try? JSONEncoder().encode(self) { d.set(data, forKey: TSettings.key) }
    }

    /// One sentence per non-empty line (same rule as the Windows app).
    var sentences: [String] {
        script.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }
}
