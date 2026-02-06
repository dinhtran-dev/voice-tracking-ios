//
//  VoiceTrackerTests.swift
//  VoiceTrackerTests
//
//  Created by Dinh Tran on 6/2/26.
//

import Testing
@testable import VoiceTracker

struct VoiceTrackerTests {

    @Test func example() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
    }

    @Test("RobotEarView loads main UI")
    func robotEarViewLoads() async throws {
        let _ = RobotEarView()
        // Simply check the view builds; add further UI checks as you expand.
        #expect(true)
    }

}
