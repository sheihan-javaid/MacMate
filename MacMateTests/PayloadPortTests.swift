//
//  PayloadPortTests.swift
//  MacMateTests
//

import Testing
import Foundation
@testable import MacMate

struct PayloadPortTests {
    private func packet(port: Any?) -> NetworkPacket {
        NetworkPacket(type: "kdeconnect.share.request", body: [:], payloadSize: 10,
                      payloadTransferInfo: port.map { ["port": $0] })
    }

    @Test func acceptsUsablePorts() {
        let cases: [(Any, UInt16)] = [(1739, 1739), ("1739", 1739), (Int64(1764), 1764), (1, 1), (65535, 65535)]
        for (raw, expected) in cases {
            #expect(packet(port: raw).payloadPort == expected, "\(raw)")
        }
    }

    @Test func rejectsEverythingElse() {
        let cases: [Any] = [0, -5, 65536, "bad", "", true, 17.5]
        for raw in cases {
            #expect(packet(port: raw).payloadPort == nil, "\(raw)")
        }
    }

    @Test func missingInfoOrPortIsNil() {
        #expect(packet(port: nil).payloadPort == nil)
        #expect(NetworkPacket(type: "x", body: [:], payloadSize: 1, payloadTransferInfo: ["other": 1]).payloadPort == nil)
    }
}
