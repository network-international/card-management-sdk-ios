# Network International iOS Card Management SDK

The Network International iOS Card Management SDK allows you to integrate with Network International standard APIs for card management. (https://developer.network.ae)
The current supported features are:
1. Get Secured Card Details : Display a card component providing the ability to show card number, expiry date, CVV and cardholder name. This supports full end to end encryption to securely transport this sensitive information.
2. Set PIN : Displays a PIN pad to allow cardholder to set a PIN on their new card. The PIN is end to end encrypted to securely transport this sensitive information
3. Change PIN: Displays two PIN pad to allow the cardholder to change their PIN by providing old & new PIN. The PINs are end to end encrypted to securely transport this sensitive information
4. Verify PIN: Displays a PIN pad to allow cardholder to verify PIN on their card. The PIN is end to end encrypted to securely transport this sensitive information

## Requirements
The Network International iOS Card Management SDK requires Xcode 15 and later and works with iOS version 15 and above.

This repository is the public **UI** (forms, XIBs, presenters). Programmatic card operations live in **Core** (`NICardManagementSDKCore`) — see the [Core README](https://github.com/network-international/card-management-sdk-core) / Bitbucket source docs. This SDK and Core are distributed through Swift Package Manager; this UI package depends on public Core `0.2.3`.

## Installation
### Swift Package Manager

With Xcode 15 or later, add `https://github.com/network-international/card-management-sdk-ios.git` as a package dependency and select the desired version.

Starting with version 3.0.0, CocoaPods integration is no longer supported. Migrate to Swift Package Manager or the manual XCFramework distribution.

### Manual XCFramework installation

The SDK is also distributed as a binary XCFramework in GitHub Releases.

1. Download `NICardManagementSDK-<version>.zip` from the release page.
2. Download `NICardManagementSDKCore.xcframework.zip` for Core 0.2.3 from the [Core release](https://github.com/network-international/card-management-sdk-core/releases/tag/0.2.3). Verify its Swift package checksum is `c7887d8298bb4bbb52e7a0297094c20358970f083c5699aaafcf9ef03a762f2e` with `swift package compute-checksum`.
3. Unzip both archives.
4. In Xcode, add both `NICardManagementSDK.xcframework` and `NICardManagementSDKCore.xcframework` to your app target's "Frameworks, Libraries, and Embedded Content" section.
5. Set both framework embedding options to `Embed & Sign`.
6. Import the SDK in Swift:

> The release package includes the XCFramework with debug symbols (`.dSYM`) so symbolicated crash logs remain available.

```swift
import NICardManagementSDK
```

The prebuilt framework is compatible with iOS 15 and later.

### iOS App Store upload workaround

Native iOS UI releases that use affected Core versions embed
`NICardManagementSDKCore.framework` without
`CFBundleShortVersionString`. This can be rejected by App Store Connect. For
SPM and manual XCFramework integrations, add a Run Script phase after
`Embed Frameworks` and before signing:

```sh
set -e
CORE_PLIST="${TARGET_BUILD_DIR}/${FRAMEWORKS_FOLDER_PATH}/NICardManagementSDKCore.framework/Info.plist"
CORE_VERSION="0.2.0"

if [ ! -f "$CORE_PLIST" ]; then
  echo "warning: NICardManagementSDKCore.framework not found"
  exit 0
fi

/usr/libexec/PlistBuddy -c "Delete :CFBundleShortVersionString" "$CORE_PLIST" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string $CORE_VERSION" "$CORE_PLIST"
```

Use the Core version resolved by your dependency graph. Run a clean archive
after adding the phase. Affected Core binaries use `ProcessInfo.systemUptime`,
so the host app must temporarily add `NSPrivacyAccessedAPICategorySystemBootTime`
with reason `35F9.1` to its existing privacy manifest:

```xml
<key>NSPrivacyAccessedAPITypes</key>
<array>
  <dict>
    <key>NSPrivacyAccessedAPIType</key>
    <string>NSPrivacyAccessedAPICategorySystemBootTime</string>
    <key>NSPrivacyAccessedAPITypeReasons</key>
    <array>
      <string>35F9.1</string>
    </array>
  </dict>
</array>
```

Merge this dictionary with existing privacy entries. The permanent Core fix
uses `DispatchTime` and no longer requires this declaration. Do not edit the SPM
cache directly; verify the SDK privacy manifest is included in the final app.

If you need to build the binary locally, use the included script:

```bash
./scripts/build-xcframework.sh
```

See `scripts/release-workflow.md` for the GitHub release workflow and version tagging process.

SDK resources are packaged in the Swift package's resource bundle or, for the
manual distribution, inside `NICardManagementSDK.framework`. When adding an SDK
XIB, include it in both `Package.swift` and the framework target's resources.
Set the module of custom classes in SDK XIBs explicitly to
`NICardManagementSDK`, rather than using the current target.

Maintainers can run resource tests for both build configurations on an iOS
simulator:

```sh
xcodebuild test -project CardManagementSDK.xcodeproj -scheme NICardManagementSDK -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO
xcodebuild test -workspace .github/PackageTests.xcworkspace -scheme CardManagementSDKTests -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO
```

Choose an available simulator if the named device is not installed.

After building the XCFramework, test the packaged binary separately:

```sh
ln -s "$PWD/release/NICardManagementSDK.xcframework" tests/BinarySmoke/NICardManagementSDK.xcframework
xcodebuild test -workspace tests/BinarySmoke/BinarySmoke.xcworkspace -scheme BinarySmokeTests -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO
rm tests/BinarySmoke/NICardManagementSDK.xcframework
```

## Integration

#### Basics
After you have installed the SDK, by following one of the above set of steps, you can import the SDK into your iOS app and used it.

Swift:
```swift
import NICardManagementSDK
```


#### Usage

###### Decide how `token` will be provided - create `tokenFetchable`(`NICardManagementTokenFetchable`), available options:
1) Implement you own provider that meet protocol requiremets
2) If you have token - you can use simple wrapper
```
let tokenFetcher = TokenFetcherFactory.makeSimpleWrapper(tokenValue: "your generated token")
```

###### Create SDK instance
Swift:
```swift
    let sdk = NICardManagementAPI(
            rootUrl: connection.baseUrl,
            cardIdentifierId: cardIdentifierId,
            cardIdentifierType: cardIdentifierType,
            bankCode: bankCode,
            tokenFetchable: tokenFetcher,
            // pass nil if there are no needs in extra headers
            extraHeadersProvider: NICardManagementExtraHeaders,
            // pass nil or add logger for debugging, like NICardManagementLogging()
            logger: NICardManagementLogger
        )
```

- Use `NICardManagementExtraHeaders` when need to add some specific httpHeaders for each SDK http request, for example to bypass additional firewalls
```swift
final class AdditionalDemoHeadersProvider: NICardManagementExtraHeaders {
    func additionalNetworkHeaders() -> [String: String] {
        return ["customField": "customValue"]
    }
}
```

###### Configure appearance

1. Card Attributes

Card Attributes has default values `NICardAttributes.zero` or `NICardAttributes.niAlwaysWhite`.
- `NICardAttributes.zero` - default fonts and `UIColor.label` will be used for card elements.
- `NICardAttributes.niAlwaysWhite` - default fonts and `UIColor.niAlwaysWhite` will be used for card elements, this color ignores Theme setting (light/dark).
- use custom configuration to provide necessary string attributes (font, color, ...) for any card details elemend
```swift
    NICardAttributes(
        // configure elements that will be masked
        shouldBeMaskedDefault: Set<UIElement.CardDetails> = Set(UIElement.CardDetails.allCases),
        // [UIElement.CardDetails: NSAttributedString]
        // provide desired attributed string for card details label
        labels: UIElement.CardDetails.allCases.reduce(into: [:], { partialResult, label in
            partialResult[label] = label.defaultAttributedText(color: .niAlwaysWhite)
        }),
        // [UIElement.CardDetails: [NSAttributedString.Key: Any]]
        // provide desired String attributes that will be applied to card details value holder
        valueAttributes: UIElement.CardDetails.allCases.reduce(into: [:], { partialResult, label in
            partialResult[label] = [.font: label.defaultValueFont, .foregroundColor: UIColor.niAlwaysWhite]
        })
```
 - Define which elements will be masked by default
 
 To directly show the card details (not masked) when card view is displayed, we expect the ```shouldBeMaskedDefault``` property to be set to emtpy set. Or concrete elements can be masked by default 
 
```swift
    let cardAttributes = NICardAttributes(shouldBeMaskedDefault: Set([.cvv]))
```

- Define labels for cardView elements
 
 To define custom texts for cardView labels - use `labels` 
 
```swift
    let cardAttributes =         NICardAttributes(
            shouldBeMaskedDefault: Set([.cvv]),
            labels: [
                .cardNumber: NSAttributedString(
                    string: "My card >>",
                    attributes: [
                        .font : UIElement.CardDetails.cardNumber.defaultLabelFont,
                        .foregroundColor: UIColor.red
                    ]
                ),
                .cvv: NSAttributedString(
                    string: "My CVV >>",
                    attributes: [
                        .font : UIElement.CardDetails.cvv.defaultLabelFont,
                        .foregroundColor: UIColor.blue
                    ]
                ),
                .cardHolder: NICardAttributes.zero.labels[.cardHolder]!,
                .expiry: NICardAttributes.zero.labels[.expiry]!,
            ]
    )
```

 - Background image customization

For the card background image, we expect a UIImage to be set. The recommended size would be 343 x 182. 

```swift
    let cardView = NICardView()
    cardView.setBackgroundImage(image: UIImage(named:"background_image"))
    cardView.updatePositioning(self.viewModel.textPositioning)
```
 - Possibility to set the text position as grouped labels
 
The card details labels are grouped as follows:
 - Card Number Group
    
 - Expiry Date & CVV Group
    
 - Card Holder Name Group
     
In order to set the position of the each group, we expect percentage (of card container view height and width) values to the following parameters: ```leftAlignment```, ```cardNumberGroupTopAlignment```, ```dateCvvGroupTopAlignment```, ```cardHolderNameGroupTopAlignment```

```swift
    let cardView = NICardView()
    cardView.updatePositioning(
         NICardDetailsTextPositioning(leftAlignment: 0.09, cardNumberGroupTopAlignment: 0.4, dateCvvGroupTopAlignment: 0.6, cardHolderNameGroupTopAlignment: 0.8)
    )
```

Most of the parameters are optional. 

    
#### Display Card Details as a view
The customer application can integrate Card Details and View Pin as a view into a UIViewController

##### Constructing Custom layout Card Details view from given UI elements.
SDK allows to build any layout for card details by getting UI elements with card details data, this will help to keep card details data protected and not pass it in a war data
```swift
let cardPresenter = sdk.buildCardDetailsPresenter(cardAttributes: NICardAttributes.zero)
// fetch data
cardPresenter.showCardDetails { errorResponse in
// check if errorResponse is not nil and handle error
}
// Composition of your layout by UI elements
let customView = UIStackView()
customView.axis = .vertical
customView.addArrangedSubview(cardPresenter.cardNumber.title)
customView.addArrangedSubview(cardPresenter.cardNumber.value)
customView.addArrangedSubview(cardPresenter.cardCvv.title)
customView.addArrangedSubview(cardPresenter.cardCvv.value)
customView.addArrangedSubview(cardPresenter.cardExpiry.title)
customView.addArrangedSubview(cardPresenter.cardExpiry.value)
customView.addArrangedSubview(cardPresenter.cardHolder.title)
customView.addArrangedSubview(cardPresenter.cardHolder.value)
```

Presenter allows copy values to clipbloard with given template
```swift
@objc func cardCopyAction() {
        let template = """
        cardNumber: %@
        cvv: %@
        expiry: %@
        """
        cardPresenter.copyToClipboard([.cardNumber, .cvv, .expiry], template: template)
        showToast(message: "Copied")
    }
```
Presenter can mask/unmask given set of elements, if set is empty - presenter will unmask all fields
```swift
cardPresenter.toggle(isMasked: Set(UIElement.CardDetails.allCases))
```

##### Constructing Card Details view.
A view of NICardView type can be added into storyboard or created programmatically
```swift
let cardView = NICardView()
```
then start the flow as below:
```swift
cardView.configure(
        cardAttributes: NICardAttributes.niAlwaysWhite,
        buttonsColor: .niAlwaysWhite, // define color for buttons
        maskableValues: Set(UIElement.CardDetails.allCases),
        service: sdk // CardDetailsService protocol, use sdk instance
    ) { errorResponse in
// check if errorResponse is not nil and handle error
}
// customize background image and text position
cardView.setBackgroundImage(image: backgroundImage)
cardView.updatePositioning(textPositioning)
```

#### Form Factory Interface
##### Display Card Details in a new screen (UIViewController).
The card info displayed are: Card Number, Expiry Date, CVV and Cardholder Name.

```swift
    sdk.displayCardDetailsForm(
        viewController: navigationViewController,
        cardAttributes: NICardAttributes.niAlwaysWhite,
        cardViewBackground: UIImage(resource: .background),
        cardViewTextPositioning: nil) { successResponse, errorResponse in
        // handle error and success
    }
```

#### Pin Form Factory Interface
A PIN-pad will be displayed into a separate screen (UIViewController). 

- provide desired text/color configuration if needed
```swift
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
```
- specify required pin type (pin length 4...6): `let pinType = NIPinFormType.dynamic`

##### Set PIN Form 

```swift
    sdk.setPinForm(type: pinType, config: pinSetConfig) { successResponse, errorResponse in
	//  handle here error and success
}
```

##### Change PIN Form 
Change PIN is a two step flow:
1.Capture current PIN 
2.Capture new PIN 

```swift
sdk.changePinForm(type: pinType, config: pinChangeConfig) { successResponse, errorResponse in
	// handle here error and success
}
```

##### Verify PIN Form 

```swift
sdk.verifyPinForm(type: pinType, config: pinVerifyConfig) { successResponse, errorResponse in
	// handle here error and success
}
```

For headless / non-UI card operations, use **Core** directly — see the [Core programmatic interface](https://github.com/network-international/card-management-sdk-core).

# Sample application
Check sample application in "Example" directory with SDK usage
