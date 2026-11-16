//
//  IdentityLineReadTests.swift
//  MacMateTests
//
//  The identity line is plaintext; TLS bytes follow it on the same socket. The
//  reader must return the line and leave everything after it unread.
//

import Testing
import Foundation
import Darwin
@testable import MacMate

struct IdentityLineReadTests {
    /// A connected pair of sockets. Writing to `writer` is read from `reader`.
    private func socketPair() -> (reader: Int32, writer: Int32) {
        var fds: [Int32] = [0, 0]
        precondition(socketpair(AF_UNIX, SOCK_STREAM, 0, &fds) == 0)
        var timeout = timeval(tv_sec: 2, tv_usec: 0)    // a stuck read fails the test, not hangs it
        setsockopt(fds[0], SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
        return (fds[0], fds[1])
    }

    private func send(_ text: String, to fd: Int32) {
        let bytes = Array(text.utf8)
        #expect(write(fd, bytes, bytes.count) == bytes.count)
    }

    private func readRest(from fd: Int32, count: Int) -> String {
        var buffer = [UInt8](repeating: 0, count: count)
        let n = read(fd, &buffer, count)
        return String(decoding: buffer[0..<max(n, 0)], as: UTF8.self)
    }

    @Test func returnsTheLineAndLeavesTheTLSBytesUnread() {
        let (reader, writer) = socketPair(); defer { close(reader); close(writer) }
        send("{\"type\":\"kdeconnect.identity\"}\n\u{16}\u{3}\u{1}TLS-CLIENT-HELLO", to: writer)

        #expect(DeviceConnection.readLine(from: reader, maxBytes: 4096) == .line(Data("{\"type\":\"kdeconnect.identity\"}".utf8)))
        #expect(readRest(from: reader, count: 64) == "\u{16}\u{3}\u{1}TLS-CLIENT-HELLO", "bytes after the newline were consumed")
    }

    @Test func waitsForALineThatArrivesInPieces() {
        let (reader, writer) = socketPair(); defer { close(reader); close(writer) }
        send("{\"a\":", to: writer)
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.15) { self.send("1}\nAFTER", to: writer) }

        #expect(DeviceConnection.readLine(from: reader, maxBytes: 4096) == .line(Data("{\"a\":1}".utf8)))
        #expect(readRest(from: reader, count: 16) == "AFTER")
    }

    @Test func rejectsALineOverTheLimit() {
        let (reader, writer) = socketPair(); defer { close(reader); close(writer) }
        send(String(repeating: "x", count: 5000), to: writer)
        #expect(DeviceConnection.readLine(from: reader, maxBytes: 4096) == .tooLong)
    }

    @Test func aLineExactlyAtTheLimitIsAccepted() {
        let (reader, writer) = socketPair(); defer { close(reader); close(writer) }
        send(String(repeating: "y", count: 100) + "\n", to: writer)
        #expect(DeviceConnection.readLine(from: reader, maxBytes: 100) == .line(Data(String(repeating: "y", count: 100).utf8)))
    }

    @Test func aClosedPeerYieldsWhatArrived() {
        let (reader, writer) = socketPair(); defer { close(reader) }
        send("{\"partial\"", to: writer)
        close(writer)
        #expect(DeviceConnection.readLine(from: reader, maxBytes: 4096) == .line(Data("{\"partial\"".utf8)))
    }

    @Test func aSilentPeerTimesOutWithNothing() {
        let (reader, writer) = socketPair(); defer { close(reader); close(writer) }
        var short = timeval(tv_sec: 0, tv_usec: 200_000)
        setsockopt(reader, SOL_SOCKET, SO_RCVTIMEO, &short, socklen_t(MemoryLayout<timeval>.size))
        #expect(DeviceConnection.readLine(from: reader, maxBytes: 4096) == .line(Data()))
    }
}
