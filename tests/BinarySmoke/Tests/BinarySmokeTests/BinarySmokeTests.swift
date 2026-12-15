import XCTest
import UIKit
import NICardManagementSDK

final class BinarySmokeTests: XCTestCase {
    @MainActor
    func testFrameworkResourcesAndForms() throws {
        let bundle = Bundle(for: NICardView.self)
        XCTAssertEqual(bundle.bundleURL.pathExtension, "framework")
        for name in ["CardDetailsViewController", "ChangePinViewController", "PinView",
                     "SetPinViewController", "VerifyPinViewController", "NIViewPinView"] {
            XCTAssertNotNil(bundle.path(forResource: name, ofType: "nib"), name)
        }
        for name in ["background_card_details", "icon_check", "icon_check_gray", "icon_clear", "icon_open_eye", "icon_close_eye"] {
            XCTAssertNotNil(UIImage(named: name, in: bundle, compatibleWith: nil), name)
        }
        for name in ["AlwaysWhite", "DarkerGray", "BackgroundColor"] {
            XCTAssertNotNil(UIColor(named: name, in: bundle, compatibleWith: nil), name)
        }

        let owner = CardDetailsOwner()
        bundle.loadNibNamed("CardDetailsViewController", owner: owner, options: nil)
        XCTAssertTrue(owner.customNICardView is NICardView)

        let viewPin = NIViewPinView(viewModel: ViewPinViewModel(config: .default, service: PendingViewPinService()))
        XCTAssertFalse(viewPin.subviews.isEmpty)

        let client = NICardManagementAPI(
            rootUrl: "https://example.invalid",
            cardIdentifierId: "card-id",
            cardIdentifierType: "EXID",
            bankCode: "BANK",
            tokenFetchable: TokenFetcherFactory.makeSimpleWrapper(tokenValue: "test-token", expiresIn: 60)
        )
        for form in 0..<3 {
            let root = UIViewController()
            let navigation = UINavigationController(rootViewController: root)
            navigation.loadViewIfNeeded()
            switch form {
            case 0:
                client.setPinForm(type: .fourDigits, viewController: root) { _, _, _ in }
            case 1:
                client.verifyPinForm(type: .fourDigits, viewController: root) { _, _, _ in }
            default:
                client.changePinForm(type: .fourDigits, viewController: root) { _, _, _ in }
            }
            let controller = try XCTUnwrap(navigation.viewControllers.last)
            XCTAssertFalse(controller === root)
            controller.loadViewIfNeeded()
            XCTAssertTrue(descendants(of: controller.view).contains {
                ($0 as? UIButton)?.title(for: .normal) == "0"
            })
        }
    }

    private func descendants(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }

    private final class CardDetailsOwner: NSObject {
        @objc var view: UIView?
        @objc var customNICardView: UIView?
    }

    private final class PendingViewPinService: ViewPinService {
        func getPin(completion: @escaping (String?, NIErrorResponse?, @escaping () -> Void) -> Void) {}
    }
}
