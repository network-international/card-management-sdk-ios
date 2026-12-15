//
//  SettingsProvider.swift
//  CardManagementSDKSwiftSample
//
//  Created by Aleksei Kiselev on 17.11.2023.
//

import Foundation
import Combine
import UIKit
import NICardManagementSDK

class SettingsProvider {
    @Published private(set) var settings: SettingsModel
    @Published private(set) var textPosition: TextPositioning

    @Published private(set) var cardBackgroundImage = UIImage(resource: .background)
    
    // Update configs for pin forms if needed
    let pinVerifyConfig = VerifyPinViewModel.Config(
        descriptionAttributedText: NSAttributedString(
            string: NISDKStrings.verify_pin_description.rawValue,
            attributes: [.font : UIElement.PinFormLabel.verifyPinDescription.defaultFont, .foregroundColor: UIColor.label]
        ),
        titleText: NISDKStrings.verify_pin_title.rawValue,
        backgroundColor: .clear
    )
    let pinChangeConfig = ChangePinViewModel.Config(
        enterCurrentPinText: NSAttributedString(
            string: NISDKStrings.change_pin_description_enter_current_pin.rawValue,
            attributes: [.font : UIFont(name: "Helvetica", size: 18) ?? UIFont.systemFont(ofSize: 18), .foregroundColor: UIColor.label]
        ),
        enterNewPinText: ChangePinViewModel.Config.default.enterNewPinText,
        reEnterNewPinText: ChangePinViewModel.Config.default.reEnterNewPinText,
        notMatchPinText: ChangePinViewModel.Config.default.notMatchPinText,
        titleText: ChangePinViewModel.Config.default.titleText,
        backgroundColor: ChangePinViewModel.Config.default.backgroundColor
    )
    let pinSetConfig = SetPinViewModel.Config.default

    
    init() {
        settings = Self.readSettings()
        textPosition = .initial
    }
    
    func updateSettings(_ settings: SettingsModel) {
        self.settings = settings
    }
    
    func updateTextPosition(_ textPosition: TextPositioning) {
        self.textPosition = textPosition
    }
}

private extension SettingsProvider {
    static func readSettings() -> SettingsModel {
        if ProcessInfo.processInfo.environment["NI_PERF_ENABLED"] == "1" {
            return readPerformanceSettings()
        }

        let plistData: (_ path: String) -> Data? = { path in
            let url = URL(filePath: path)
            return try? Data(contentsOf: url)
        }
        
        guard
            let path = Bundle.main.path(forResource: "Settings", ofType: "plist"),
            let data = plistData(path),
            let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let dict = plist["CardView"] as? [String: Any],
            let settings = SettingsModel.decode(from: dict)
        else { return .zero }
        
        return settings
    }

    static func readPerformanceSettings() -> SettingsModel {
        let environment = ProcessInfo.processInfo.environment
        guard
            let encoded = environment["NI_PERF_CONFIG_BASE64"],
            let data = Data(base64Encoded: encoded),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            fatalError("Performance configuration is missing or invalid")
        }

        func required(_ key: String) -> String {
            guard
                let value = (object[key] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                !value.isEmpty
            else {
                fatalError("Performance configuration is missing '\(key)'")
            }
            return value
        }

        let credentials: SettingsModel.Credentials
        if let token = (object["token"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty {
            credentials = .staticToken(token)
        } else {
            credentials = .demoTokenFetcher(
                .init(
                    tokenUrl: required("tokenUrl"),
                    clientId: required("clientId"),
                    clientSecret: required("clientSecret")
                )
            )
        }

        return SettingsModel(
            connection: .init(baseUrl: required("rootUrl"), bankCode: required("bankCode")),
            cardIdentifier: .init(
                Id: required("cardIdentifierId"),
                type: required("cardIdentifierType")
            ),
            pinType: .initial,
            credentials: credentials
        )
    }
}

fileprivate extension SettingsModel {
    static var zero: SettingsModel {
        .init(
            connection: .init(baseUrl: "", bankCode: "FICODE"),
            cardIdentifier: .init(Id: "", type: ""),
            pinType: .initial, 
            credentials: .staticToken("")
        )
    }
}

// Have to use proxy, as NICardDetailsTextPositioning's fields has internal access level
struct TextPositioning {
    static var initial: TextPositioning {
        TextPositioning(
            leftAlignment: 0.1,
            cardNumberGroupTopAlignment: 0.1,
            dateCvvGroupTopAlignment: 0.4,
            cardHolderNameGroupTopAlignment: 0.7
        )
    }
    
    var leftAlignment: Double = Self.initial.leftAlignment
    var cardNumberGroupTopAlignment: Double = Self.initial.cardNumberGroupTopAlignment
    var dateCvvGroupTopAlignment: Double = Self.initial.dateCvvGroupTopAlignment
    var cardHolderNameGroupTopAlignment: Double = Self.initial.cardHolderNameGroupTopAlignment
    
    var sdkValue: NICardDetailsTextPositioning {
        NICardDetailsTextPositioning(
            leftAlignment: leftAlignment,
            cardNumberGroupTopAlignment: cardNumberGroupTopAlignment,
            dateCvvGroupTopAlignment: dateCvvGroupTopAlignment,
            cardHolderNameGroupTopAlignment: cardHolderNameGroupTopAlignment
        )
    }
}
