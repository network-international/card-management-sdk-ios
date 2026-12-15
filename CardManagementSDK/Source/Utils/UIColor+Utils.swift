//
//  UIColor+Utils.swift
//  NICardManagementSDK
//
//  Created by Paula Radu on 04.11.2022.
//

import NICardManagementSDKCore
import UIKit

extension UIColor {
    public static let niAlwaysWhite =
        UIColor(named: "AlwaysWhite", in: Bundle.sdkBundle, compatibleWith: .none) ?? .white
    static let darkerGray =
        UIColor(named: "DarkerGray", in: Bundle.sdkBundle, compatibleWith: .none) ?? .systemGray4
    static let backgroundColor = UIColor(named: "BackgroundColor", in: Bundle.sdkBundle, compatibleWith: .none)
}
