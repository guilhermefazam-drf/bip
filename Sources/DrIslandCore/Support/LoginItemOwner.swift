/// Which copies of the app may ask macOS about «Abrir ao iniciar sessão no Mac». Every copy has the same bundle identifier,
/// and macOS keeps one login item for it with the path of the last copy that asked, even if only for its state: a test copy
/// that opened the settings took the place of the user's app, which then did not open at login.
public enum LoginItemOwner {
    /// macOS empties these; the copy it makes of a quarantined app (App Translocation) is under `/private/var/folders`.
    private static let temporary = ["/tmp/", "/private/tmp/", "/var/folders/", "/private/var/folders/"]

    /// `isTestCopy`: built with `APP_OVERRIDE`. `isReadOnlyVolume`: opened from the disk image, which will not be there.
    public static func canOwn(path: String, isTestCopy: Bool, isReadOnlyVolume: Bool = false) -> Bool {
        !isTestCopy && !isReadOnlyVolume && !temporary.contains { path.hasPrefix($0) }
    }
}
