import Foundation

/// A copy of the app for trying a new installation (`DRIslandNoGist` in its Info.plist): it never reads or writes the
/// gist, does not inherit older settings and keeps its secrets apart from the real app's.
public enum TestCopy {
    public static let isOn = Bundle.main.object(forInfoDictionaryKey: "DRIslandNoGist") as? Bool == true
}
