import Foundation
import GameCore

/// Loads level definitions bundled as JSON resources.
enum LevelLoader {
    /// Decodes `<name>.json` from the app bundle into a `LevelConfig`.
    /// Traps on a missing or malformed level — these are authored assets that
    /// must be valid at ship time, so failing loudly in development is correct.
    static func load(_ name: String) -> LevelConfig {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
            fatalError("Missing level resource: \(name).json")
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(LevelConfig.self, from: data)
        } catch {
            fatalError("Failed to decode \(name).json: \(error)")
        }
    }
}
