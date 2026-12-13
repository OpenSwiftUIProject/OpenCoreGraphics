//
//  CGDataConsumerTests.swift
//  OpenCoreGraphicsShimsTests

import CoreFoundation
import Foundation
import OpenCoreGraphicsShims
import Testing

struct CGDataConsumerTests {
    private struct State {
        var bytes: [UInt8] = []
        var releases = 0
    }

    @Test
    func copiesCallbacksAndReleasesInfoOnce() throws {
        var state = State()
        try withUnsafeMutablePointer(to: &state) { info in
            var callbacks = CGDataConsumerCallbacks(putBytes: { info, buffer, count in
                let written = min(count, 2)
                let bytes = UnsafeRawBufferPointer(start: buffer, count: written)
                info!.assumingMemoryBound(to: State.self).pointee.bytes.append(contentsOf: bytes)
                return written
            }, releaseConsumer: { info in
                info!.assumingMemoryBound(to: State.self).pointee.releases += 1
            })
            let consumer = try #require(CGDataConsumer(info: info, cbks: &callbacks))
            callbacks = CGDataConsumerCallbacks()
            #if !OPENCOREGRAPHICS_COREGRAPHICS
            #expect(write([1, 2, 3], to: consumer) == 2)
            #expect(write([4], to: consumer) == 1)
            #expect(info.pointee.bytes == [1, 2, 4])
            #endif
            withExtendedLifetime(consumer) {
                #expect(info.pointee.releases == 0)
            }
        }
        #expect(state.releases == 1)
    }

    @Test
    func fileConsumerRequiresExistingParent() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("output")
        #expect(CGDataConsumer(url: try fileURL(url)) == nil)
    }

    private func fileURL(_ url: URL) throws -> CFURL {
        try url.withUnsafeFileSystemRepresentation { path in
            let path = try #require(path)
            return try #require(CFURLCreateFromFileSystemRepresentation(
                nil, UnsafeRawPointer(path).assumingMemoryBound(to: UInt8.self), strlen(path), false
            ))
        }
    }

    #if !OPENCOREGRAPHICS_COREGRAPHICS
    @Test
    func missingWriteCallbackStillReleasesInfo() throws {
        var state = State()
        try withUnsafeMutablePointer(to: &state) { info in
            var callbacks = CGDataConsumerCallbacks()
            callbacks.releaseConsumer = { info in
                info!.assumingMemoryBound(to: State.self).pointee.releases += 1
            }
            let consumer = try #require(CGDataConsumer(info: info, cbks: &callbacks))
            #expect(write([1], to: consumer) == 0)
        }
        #expect(state.releases == 1)
    }

    @Test
    func overwritesDataFromTheStartAndExtendsIt() throws {
        let data = try #require(CFDataCreateMutable(nil, 0))
        CFDataAppendBytes(data, [7, 8, 9], 3)
        let consumer = try #require(CGDataConsumer(data: data))
        #expect(write([1, 2], to: consumer) == 2)
        #expect(bytes(of: data) == [1, 2, 9])
        #expect(write([3, 4], to: consumer) == 2)
        #expect(bytes(of: data) == [1, 2, 3, 4])
    }

    @Test
    func truncatesFileAndWritesInOrder() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(repeating: 0, count: 8).write(to: url)
        do {
            let consumer = try #require(CGDataConsumer(url: fileURL(url)))
            #expect(write([1], to: consumer) == 1)
            #expect(write([2, 3], to: consumer) == 2)
        }
        #expect(try Data(contentsOf: url) == Data([1, 2, 3]))
    }

    private func write(_ bytes: [UInt8], to consumer: CGDataConsumer) -> Int {
        bytes.withUnsafeBytes { CGDataConsumerPutBytes(consumer, $0.baseAddress!, $0.count) }
    }

    private func bytes(of data: CFData) -> [UInt8] {
        Array(UnsafeBufferPointer(start: CFDataGetBytePtr(data), count: CFDataGetLength(data)))
    }
    #endif
}
