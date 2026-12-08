import Foundation
import Testing
@testable import TouchPlatform

// TouchBridge runs on macOS 11 and later. Where a call is newer than that, the helpers in Compatibility.swift make
// the same call as before on newer systems and use a stand-in on older ones; these tests hold the stand-ins to
// the same results.

/// What the app appends: the launch agent, log, lock and press files, a bundle's frameworks; plus an existing
/// directory (no trailing slash from a disk check) and a path that asks to be a directory.
private let appendedPaths = [
    "Library/LaunchAgents/com.theofanis.touchbridge.agent.plist",
    "Library/Logs/TouchBridge",
    "Library/Application Support/TouchBridge",
    "Library/Application Support/TouchBridge/press.json",
    "probe-20261208-215301-summary.txt",
    "Contents/Frameworks",
    "Library",
    "some folder/",
]

@available(macOS 13, *)
@Test(arguments: appendedPaths)
func theMacOS11PathJoinBuildsTheSameURL(path: String) {
    for base in [FileManager.default.homeDirectoryForCurrentUser, FileManager.default.temporaryDirectory,
                 URL(fileURLWithPath: "/System/Applications/Calculator.app")] {
        #expect(base.legacyAppendingPath(path) == base.appending(path: path))
        #expect(base.appendingPath(path) == base.appending(path: path))
    }
}

@Test func theMacOS11ClockStampIsTheTimeOfDayInMilliseconds() {
    let date = Date(timeIntervalSince1970: 1_765_043_200.125)   // 17:46:40.125 UTC
    #expect(Compatibility.legacyClockStamp(date, timeZone: TimeZone(identifier: "UTC")!) == "17:46:40.125")
}

@Test func theMacOS11SleepTurnsAnyDurationIntoNanosecondsWithoutTrapping() {
    #expect(Compatibility.nanoseconds(0.5) == 500_000_000)
    #expect(Compatibility.nanoseconds(90) == 90_000_000_000)
    #expect(Compatibility.nanoseconds(0) == 0)
    #expect(Compatibility.nanoseconds(-1) == 0)
    #expect(Compatibility.nanoseconds(.nan) == 0)
    #expect(Compatibility.nanoseconds(.infinity) == .max)
    #expect(Compatibility.nanoseconds(1e30) == .max)
}

@Test func sleepingForSecondsWaits() async throws {
    let start = Date()
    try await Task.sleep(seconds: 0.05)
    #expect(Date().timeIntervalSince(start) >= 0.045)
}
