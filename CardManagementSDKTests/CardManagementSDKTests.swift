//
//  CardManagementSDKTests.swift
//  CardManagementSDKTests
//

import XCTest
import UIKit
@testable import NICardManagementSDK

final class CardManagementSDKTests: XCTestCase {
    @MainActor
    func testPinViewNibInstantiatesCustomClasses() throws {
        let pinView = try XCTUnwrap(PinView.fromBundle)
        let buttons = descendants(of: pinView).compactMap { $0 as? UIButton }
        let zeroButton = try XCTUnwrap(buttons.first { $0.title(for: .normal) == "0" })
        XCTAssertTrue(zeroButton is KeyboardButton)
        XCTAssertEqual(descendants(of: pinView).filter { $0 is DotView }.count, 6)
        pinView.layoutIfNeeded()
        XCTAssertEqual(zeroButton.titleColor(for: .normal), UIColor.darkerGray)

        let confirm = try XCTUnwrap(buttons.first {
            $0.actions(forTarget: pinView, forControlEvent: .touchUpInside)?.contains("confirmButtonAction:") == true
        })
        let delete = try XCTUnwrap(buttons.first {
            $0.actions(forTarget: pinView, forControlEvent: .touchUpInside)?.contains("deleteButtonAction:") == true
        })
        XCTAssertNotNil(confirm.image(for: .normal))
        XCTAssertNotNil(confirm.image(for: .selected))
        XCTAssertNotNil(confirm.image(for: .disabled))
        XCTAssertNotNil(delete.image(for: .normal))
        XCTAssertNotNil(delete.image(for: .selected))
        XCTAssertEqual(confirm.image(for: .normal)?.pngData(), Bundle.sdkImage(named: "icon_check").pngData())
        XCTAssertEqual(confirm.image(for: .selected)?.pngData(), Bundle.sdkImage(named: "icon_check").pngData())
        XCTAssertEqual(confirm.image(for: .disabled)?.pngData(), Bundle.sdkImage(named: "icon_check_gray").pngData())
        XCTAssertEqual(delete.image(for: .normal)?.pngData(), Bundle.sdkImage(named: "icon_clear").pngData())
        XCTAssertEqual(delete.image(for: .selected)?.pngData(), Bundle.sdkImage(named: "icon_clear").pngData())
    }

    @MainActor
    func testCardDetailsNibInstantiatesCardView() {
        let owner = CardDetailsNibOwner()
        let bundle = Bundle.sdkResources
        bundle.loadNibNamed("CardDetailsViewController", owner: owner, options: nil)
        XCTAssertTrue(owner.customNICardView is NICardView)
    }

    @MainActor
    func testPinFormsLoadTheirNibs() {
        let client = makeClient()
        let controllers: [UIViewController] = [
            SetPinViewController(viewModel: SetPinViewModel(config: .default, formType: .fourDigits, service: client)),
            VerifyPinViewController(viewModel: VerifyPinViewModel(config: .default, formType: .fourDigits, service: client)),
            ChangePinViewController(viewModel: ChangePinViewModel(config: .default, formType: .fourDigits, service: client)),
        ]

        for controller in controllers {
            controller.loadViewIfNeeded()
            XCTAssertTrue(descendants(of: controller.view).contains { $0 is PinView }, "\(type(of: controller))")
            XCTAssertTrue(descendants(of: controller.view).contains { $0 is UIActivityIndicatorView }, "\(type(of: controller))")
        }
    }

    @MainActor
    func testViewPinNibConnectsOutlets() {
        let viewModel = ViewPinViewModel(config: .default, service: PendingViewPinService())
        let view = NIViewPinView(viewModel: viewModel)
        XCTAssertNotNil(view.firstDigit)
        XCTAssertNotNil(view.sixthDigit)
        XCTAssertNotNil(view.borderView)
        XCTAssertNotNil(view.activityIndicator)
    }

    @MainActor
    func testSDKAssetsAreInResourceBundle() {
        #if SWIFT_PACKAGE
        XCTAssertEqual(Bundle.sdkResources.bundleURL, Bundle.module.bundleURL)
        #else
        XCTAssertEqual(Bundle.sdkResources.bundleURL, Bundle(for: PinView.self).bundleURL)
        #endif
        for name in ["background_card_details", "icon_check", "icon_check_gray", "icon_clear", "icon_open_eye", "icon_close_eye"] {
            XCTAssertNotNil(UIImage(named: name, in: Bundle.sdkResources, compatibleWith: nil), name)
        }
        for name in ["AlwaysWhite", "DarkerGray", "BackgroundColor"] {
            XCTAssertNotNil(UIColor(named: name, in: Bundle.sdkResources, compatibleWith: nil), name)
        }
        let light = UITraitCollection(userInterfaceStyle: .light)
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        XCTAssertNotEqual(UIColor.backgroundColor.resolvedColor(with: light), UIColor.backgroundColor.resolvedColor(with: dark))
        XCTAssertNotEqual(UIColor.darkerGray.resolvedColor(with: light), UIColor.darkerGray.resolvedColor(with: dark))

        let eye = EyeButton()
        eye.isSelected = false
        XCTAssertNotNil(eye.image(for: .normal))
        XCTAssertEqual(eye.image(for: .normal)?.pngData(), Bundle.sdkImage(named: "icon_open_eye").pngData())
        eye.isSelected = true
        XCTAssertNotNil(eye.image(for: .normal))
        XCTAssertEqual(eye.image(for: .normal)?.pngData(), Bundle.sdkImage(named: "icon_close_eye").pngData())
    }

    private func descendants(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }

    func testCoreFacadeIsReexported() {
        let client = makeClient()
        XCTAssertEqual(NICardManagementAPI.version, "0.2.0")
        XCTAssertTrue(client is FormCoordinatorService)
        XCTAssertTrue(client is ViewPinService)
    }

    private func makeClient() -> NICardManagementAPI {
        NICardManagementAPI(
            rootUrl: "https://example.invalid",
            cardIdentifierId: "card-id",
            cardIdentifierType: "EXID",
            bankCode: "BANK",
            tokenFetchable: TokenFetcherFactory.makeSimpleWrapper(tokenValue: "test-token", expiresIn: 60)
        )
    }

    private final class CardDetailsNibOwner: NSObject {
        @objc var view: UIView?
        @objc var customNICardView: UIView?
    }

    private final class PendingViewPinService: ViewPinService {
        func getPin(completion: @escaping (String?, NIErrorResponse?, @escaping () -> Void) -> Void) {}
    }
}
