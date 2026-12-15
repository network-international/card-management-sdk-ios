//
//  Bundle+Utils.swift
//  NICardManagementSDK
//
//  Created by Paula Radu on 02.11.2022.
//

import NICardManagementSDKCore
import Foundation
import UIKit

class NISDKBundleLocator {}

extension Bundle {
    private static let sdkResourceBundleNames = [
        "NICardManagementSDK_NICardManagementSDK",
        "NICardManagementSDKResources",
    ]

    static var sdkBundle: Bundle {
        let frameworkBundle = Bundle(for: NISDKBundleLocator.self)
        var candidateBundles: [Bundle] = [
            frameworkBundle,
            Bundle.main
        ]
        #if SWIFT_PACKAGE
        candidateBundles.insert(Bundle.module, at: 0)
        #endif

        for candidate in candidateBundles {
            for resourceBundleName in sdkResourceBundleNames {
                if let bundleURL = candidate.url(
                    forResource: resourceBundleName,
                    withExtension: "bundle"
                ), let bundle = Bundle(url: bundleURL) {
                    return bundle
                }
            }
        }

        return frameworkBundle
    }

    static func sdkImage(named imageName: String) -> UIImage? {
        let candidates: [Bundle] = [
            sdkBundle,
            Bundle(for: NISDKBundleLocator.self),
            Bundle.main
        ]

        for bundle in candidates {
            if let image = UIImage(named: imageName, in: bundle, compatibleWith: nil) {
                return image
            }
        }

        return UIImage(named: imageName)
    }

    static func nibBundle(named nibName: String) -> Bundle {
        let frameworkBundle = Bundle(for: NISDKBundleLocator.self)
        var candidateBundles: [Bundle] = [frameworkBundle]

        for resourceBundleName in sdkResourceBundleNames {
            for candidate in [frameworkBundle, Bundle.main] {
                if let resourceBundleURL = candidate.url(
                    forResource: resourceBundleName,
                    withExtension: "bundle"
                ), let resourceBundle = Bundle(url: resourceBundleURL) {
                    candidateBundles.insert(resourceBundle, at: 1)
                }
            }
        }
        #if SWIFT_PACKAGE
        candidateBundles.insert(Bundle.module, at: 0)
        #endif

        if Bundle.main !== frameworkBundle {
            candidateBundles.append(Bundle.main)
        }

        for bundle in candidateBundles {
            if bundle.path(forResource: nibName, ofType: "nib") != nil {
                return bundle
            }
        }

        return frameworkBundle
    }
}
