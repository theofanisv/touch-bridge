import Foundation

/// What macOS 11 and 12 lack, in one place. Each helper makes the same call as before where the system has it, so
/// newer Macs run exactly what they ran before, and uses a stand-in on older systems. CompatibilityTests hold the
/// stand-ins to the same results.
enum Compatibility {
    /// The clock stamp before macOS 12: the time of day in 24 hours, with milliseconds.
    static func legacyClockStamp(_ date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }

    /// `seconds` in nanoseconds for `Task.sleep(nanoseconds:)`: zero for a negative or undefined duration, the
    /// longest possible for one too long to count.
    static func nanoseconds(_ seconds: Double) -> UInt64 {
        let nanoseconds = seconds * 1_000_000_000
        guard nanoseconds > 0 else { return 0 }   // also NaN
        return nanoseconds < Double(UInt64.max) ? UInt64(nanoseconds) : .max
    }
}

extension URL {
    /// `appending(path:)` (macOS 13 and later), or the same URL built the older way.
    public func appendingPath(_ path: String) -> URL {
        if #available(macOS 13, *) { return appending(path: path) }
        return legacyAppendingPath(path)
    }

    /// As `appending(path:)` decides: a directory only when the path ends in "/", without reading the disk.
    func legacyAppendingPath(_ path: String) -> URL {
        appendingPathComponent(path, isDirectory: path.hasSuffix("/"))
    }
}

extension Date {
    /// The time of day with milliseconds, as log lines begin (17:46:40.125).
    public var clockStamp: String {
        if #available(macOS 12, *) {
            return formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits).secondFraction(.fractional(3)))
        }
        return Compatibility.legacyClockStamp(self)
    }
}

extension Task where Success == Never, Failure == Never {
    /// Suspends for `seconds`: `sleep(for:)` (macOS 13 and later), or `sleep(nanoseconds:)` before.
    public static func sleep(seconds: Double) async throws {
        if #available(macOS 13, *) {
            try await Self.sleep(for: .seconds(seconds))
        } else {
            try await Self.sleep(nanoseconds: Compatibility.nanoseconds(seconds))
        }
    }
}
