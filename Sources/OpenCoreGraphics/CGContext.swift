//
//  CGContext.swift
//  OpenCoreGraphics
//
//  Created by Kyle on 1/11/26.

public import Foundation

public class CGContext: Hashable {
    public private(set) var boundingBoxOfClipPath: CGRect = .zero
    public private(set) var blendMode: CGBlendMode = .normal

    public init() {}

    public func setBlendMode(_ mode: CGBlendMode) {
        blendMode = mode
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }

    public static func == (lhs: CGContext, rhs: CGContext) -> Bool {
        lhs === rhs
    }
}
