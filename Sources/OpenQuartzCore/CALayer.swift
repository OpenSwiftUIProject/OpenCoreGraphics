//
//  CALayer.swift
//  OpenCoreGraphics
//
//  Created by Kyle on 1/11/26.

public struct CALayerContentsFormat: RawRepresentable, Equatable, Hashable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let RGBA8Uint = CALayerContentsFormat(rawValue: "RGBA8")
    public static let RGBA16Float = CALayerContentsFormat(rawValue: "RGBAh")
    public static let gray8Uint = CALayerContentsFormat(rawValue: "Gray8")
    public static let automatic = CALayerContentsFormat(rawValue: "Automatic")
}

open class CALayer {
    public init() {}

    open weak var delegate: CALayerDelegate?

    open var contents: CGImage?

    open var contentsScale: CGFloat = 1.0

    open var contentsFormat: CALayerContentsFormat = .RGBA8Uint
}

extension CALayer: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }

    public static func == (lhs: CALayer, rhs: CALayer) -> Bool {
        return lhs === rhs
    }
}

public protocol CALayerDelegate: AnyObject {
    func action(forKey event: String) -> CABasicAnimation?
}
