//
//  Bundle+Utils.swift
//  NICardManagementSDK
//
//  Created by Paula Radu on 02.11.2022.
//

import NICardManagementSDKCore
import Foundation
import UIKit

private class NISDKBundleLocator {}

extension Bundle {
    static var sdkResources: Bundle {
        #if SWIFT_PACKAGE
        return .module
        #else
        return Bundle(for: NISDKBundleLocator.self)
        #endif
    }

    static func sdkImage(named imageName: String) -> UIImage {
        guard let image = UIImage(named: imageName, in: sdkResources, compatibleWith: nil) else {
            preconditionFailure("Missing SDK image '\(imageName)' in \(sdkResources.bundleURL)")
        }
        return image
    }
}
