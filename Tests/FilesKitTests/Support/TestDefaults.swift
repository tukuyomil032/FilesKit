// SPDX-License-Identifier: MIT

import Foundation

/// Settings kept in memory, so tests leave nothing in ~/Library/Preferences.
/// A change is announced as UserDefaults announces its own.
final class TestDefaults: UserDefaults {
    private var values: [String: Any] = [:]
    /// UserDefaults may be used from any thread.
    private let lock = NSLock()

    static func make() -> UserDefaults { TestDefaults() }

    override func object(forKey key: String) -> Any? { lock.withLock { values[key] } }
    override func string(forKey key: String) -> String? { object(forKey: key) as? String }
    override func stringArray(forKey key: String) -> [String]? { object(forKey: key) as? [String] }
    override func bool(forKey key: String) -> Bool { object(forKey: key) as? Bool ?? false }
    override func double(forKey key: String) -> Double { object(forKey: key) as? Double ?? 0 }
    override func dictionaryRepresentation() -> [String: Any] { lock.withLock { values } }

    override func set(_ value: Any?, forKey key: String) {
        lock.withLock { values[key] = value }
        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: self)
    }

    override func set(_ value: Bool, forKey key: String) { set(value as Any?, forKey: key) }
    override func set(_ value: Double, forKey key: String) { set(value as Any?, forKey: key) }
    override func removeObject(forKey key: String) { set(nil, forKey: key) }
}
