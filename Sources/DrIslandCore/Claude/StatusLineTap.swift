/// The small shell script put in front of the user's status line command: it passes what Claude Code sends on, unchanged,
/// and keeps only the usage percentages and their reset times.
public enum StatusLineTap {
    /// The command stays written in Claude Code's settings, so it keeps working with the app and its files deleted.
    static let prefix =
        "{ t=\"$HOME/Library/Application Support/DrIsland/usage-tap.sh\"; if [ -x \"$t\" ]; then \"$t\"; else cat; fi; } | {\n"
    static let suffix = "\n}"
    /// Stands for «there was no status line»: it reads the input and writes nothing.
    static let silent = "cat >/dev/null # dr-island: sem status line"

    public static func wrap(_ command: String?) -> String { prefix + (command ?? silent) + suffix }

    /// What was wrapped: nil when the command is not ours, `.some(nil)` when there was no status line.
    public static func unwrap(_ command: String) -> String?? {
        guard command.hasPrefix(prefix), command.hasSuffix(suffix), command.count >= prefix.count + suffix.count else { return nil }
        let inner = String(command.dropFirst(prefix.count).dropLast(suffix.count))
        return inner == silent ? .some(nil) : .some(inner)
    }

    /// Whether a command can sit between the braces: an empty one or a trailing line continuation would break the shell.
    static func canWrap(_ command: String) -> Bool {
        !command.allSatisfy(\.isWhitespace) && command.reversed().prefix { $0 == "\\" }.count % 2 == 0
    }

    public static let script = #"""
        #!/bin/sh
        # Dr Island: passes Claude Code's status line input on unchanged and keeps only the usage percentages.
        trap '' PIPE
        input=$(cat; printf x)
        input=${input%x}
        # In a subshell: when the command after this one has already left, what /bin/sh could not write would stay in
        # its buffer and end up mixed into the next thing read.
        (printf '%s' "$input") 2>/dev/null
        # Nothing more goes to the status line, so the command after this one does not wait for the saving.
        exec >/dev/null 2>&1
        (
            dir="$HOME/Library/Application Support/DrIsland"
            file="$dir/usage.json"
            [ -d "$dir" ] || exit 0
            [ ${#input} -le 200000 ] || exit 0

            number() {
                case $1 in '' | *[!0-9.]* | *.*.* | .* | *.) return 1 ;; esac
            }
            sent() { printf '%s' "$input" | /usr/bin/plutil -extract "rate_limits.$1" raw -o - -; }
            saved() { /usr/bin/plutil -extract "$1" raw -o - "$file"; }

            body=
            for window in five_hour seven_day; do
                used=$(sent "$window.used_percentage") && number "$used" || continue
                resets=$(sent "$window.resets_at") && number "$resets" || resets=
                # A lower value for the same window comes from an idle session with an old reading: keep what is there.
                if [ -n "$resets" ] && [ "$(saved "$window.resets_at")" = "$resets" ]; then
                    before=$(saved "$window.used_percentage") && number "$before" \
                        && awk -v a="$used" -v b="$before" 'BEGIN { exit !(a + 0 < b + 0) }' && exit 0
                fi
                body="$body\"$window\":{\"used_percentage\":$used${resets:+,\"resets_at\":$resets}},"
            done
            [ -n "$body" ] || exit 0

            umask 077
            new="$dir/.usage.$$"
            printf '{%s"received_at":%s}\n' "$body" "$(date +%s)" >"$new" && mv -f "$new" "$file"
        ) &
        """#
}
