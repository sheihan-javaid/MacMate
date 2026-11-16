//
//  MacMateLogTests.swift
//  MacMateTests
//

import Testing
@testable import MacMate

struct MacMateLogTests {
    @Test func normalRunsWriteTheRealLog() {
        #expect(MacMateLogFile.fileName(environment: [:]) == "macmate.log")
        #expect(MacMateLogFile.fileName(environment: ["HOME": "/Users/someone"]) == "macmate.log")
    }

    @Test func testRunsWriteTheirOwnLog() {
        for key in ["XCTestConfigurationFilePath", "XCTestBundlePath", "XCTestSessionIdentifier"] {
            #expect(MacMateLogFile.fileName(environment: [key: "/tmp/x"]) == "macmate-tests.log", "\(key)")
        }
    }

    @Test func thisTestRunIsRecognisedAsATestRun() {
        // The real environment of this process: if detection broke, tests would
        // be writing to the user's real log again.
        #expect(MacMateLogFile.fileName() == "macmate-tests.log")
    }
}
