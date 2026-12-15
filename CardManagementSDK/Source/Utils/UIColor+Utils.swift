//
//  UIColor+Utils.swift
//  NICardManagementSDK
//
//  Created by Paula Radu on 04.11.2022.
//

import NICardManagementSDKCore
import UIKit

extension UIColor {
    public static let niAlwaysWhite = sdkColor(named: "AlwaysWhite")
    static let darkerGray = sdkColor(named: "DarkerGray")
    static let backgroundColor = sdkColor(named: "BackgroundColor")

    private static func sdkColor(named name: String) -> UIColor {
        guard let color = UIColor(named: name, in: Bundle.sdkResources, compatibleWith: nil) else {
            preconditionFailure("Missing SDK color '\(name)' in \(Bundle.sdkResources.bundleURL)")
        }
        return color
    }
}
