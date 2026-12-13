//
//  CGDataConsumer.swift
//  OpenCoreGraphics

public import CoreFoundation
public import Foundation

public typealias CGDataConsumerPutBytesCallback = @convention(c) (
    UnsafeMutableRawPointer?, UnsafeRawPointer, Int
) -> Int

public typealias CGDataConsumerReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void

@frozen
public struct CGDataConsumerCallbacks: Sendable {
    public var putBytes: CGDataConsumerPutBytesCallback?
    public var releaseConsumer: CGDataConsumerReleaseInfoCallback?

    public init() {
        self.init(putBytes: nil, releaseConsumer: nil)
    }

    public init(
        putBytes: CGDataConsumerPutBytesCallback?,
        releaseConsumer: CGDataConsumerReleaseInfoCallback?
    ) {
        self.putBytes = putBytes
        self.releaseConsumer = releaseConsumer
    }
}

public final class CGDataConsumer: Foundation.NSObject {
    // The fallback class has no registered Core Foundation type.
    public static let typeID = CFTypeID(bitPattern: ObjectIdentifier(CGDataConsumer.self))

    private enum Destination {
        case callbacks(UnsafeMutableRawPointer?, CGDataConsumerCallbacks)
        case data(CFMutableData)
        case file(CFWriteStream)
    }

    private let destination: Destination
    private var offset = 0

    public init?(info: UnsafeMutableRawPointer?, cbks: UnsafePointer<CGDataConsumerCallbacks>) {
        destination = .callbacks(info, cbks.pointee)
    }

    public init?(data: CFMutableData) {
        destination = .data(data)
    }

    public init?(url: CFURL) {
        guard let stream = CFWriteStreamCreateWithFile(nil, url), CFWriteStreamOpen(stream) else {
            return nil
        }
        destination = .file(stream)
    }

    deinit {
        switch destination {
        case let .callbacks(info, callbacks):
            callbacks.releaseConsumer?(info)
        case .data:
            break
        case let .file(stream):
            CFWriteStreamClose(stream)
        }
    }

    fileprivate func putBytes(_ buffer: UnsafeRawPointer, count: Int) -> Int {
        guard count >= 0 else { return 0 }
        switch destination {
        case let .callbacks(info, callbacks):
            return callbacks.putBytes?(info, buffer, count) ?? 0
        case let .data(data):
            // Overwrite from the current position and preserve any unwritten suffix.
            guard count > 0, count <= Int.max - offset else { return 0 }
            let length = CFDataGetLength(data)
            if offset > length {
                CFDataSetLength(data, offset)
            }
            let range = CFRange(location: offset, length: min(count, max(0, length - offset)))
            CFDataReplaceBytes(data, range, buffer.assumingMemoryBound(to: UInt8.self), count)
            offset += count
            return count
        case let .file(stream):
            return max(0, CFWriteStreamWrite(stream, buffer.assumingMemoryBound(to: UInt8.self), count))
        }
    }
}

public func CGDataConsumerPutBytes(_ consumer: CGDataConsumer, _ buffer: UnsafeRawPointer, _ count: Int) -> Int {
    consumer.putBytes(buffer, count: count)
}
