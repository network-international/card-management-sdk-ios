# iOS Card Management SDK 3.1.2

## Fixed

- Upgrade Core to `0.2.3`, adding `CFBundleShortVersionString` and privacy metadata to the iOS XCFramework.
- Ship `PrivacyInfo.xcprivacy` with the iOS UI framework and source package.
- Document the App Store workaround for affected older Core frameworks.
- Derive the XCFramework ZIP filename from `MARKETING_VERSION` and fail if either built framework version differs.

Swift Package Manager consumers should upgrade to `3.1.2`.

# iOS Card Management SDK 3.1.1

This release uses NICardManagementSDKCore `0.2.0`.

## Fixes

- Fix Swift Package Manager resource bundle selection for SDK XIBs, images, and colors.
- Fix Swift module references in SDK XIBs that caused PIN forms to crash when loaded through Swift Package Manager.
- Use the framework's own bundle for resources in the manual XCFramework distribution.
- Add resource and form tests for Swift Package Manager, the framework target, and the packaged XCFramework.

## Earlier versions

Swift Package Manager consumers should upgrade to 3.1.1:

- **2.2.0:** The package does not resolve its Core dependency with the published remote package identity.
- **3.0.0:** SDK XIBs may not be found at runtime, causing PIN forms and View PIN to fail.
- **3.1.0:** PIN forms can crash because XIB custom classes reference the wrong Swift module.

The published 3.0.0 and 3.1.0 XCFrameworks passed resource and PIN-form smoke tests; these warnings concern Swift Package Manager integration.

## Previous release notes

### 3.1.0

#### Improvements

- Upgrade the SDK to public Core `0.2.0`.
- Add structured, metadata-only Core network observer support for performance diagnostics.
- Support `uniqueReferenceCode` from error responses through the Core error contract.
- Add sample-hosted XCUITest performance coverage for cold, warm, and subsequent card-details flows.
- Keep performance configuration out of tracked files and redact secrets from logs/reports.

#### Fixes

- Restore SwiftPM resource lookup for bundled SDK assets.
- Remove hard-coded/expired integration values from the sample application.
- Add a bounded Xcode result finalization wrapper for Xcode 27 test runs.
- Update CI and manual validation for public Core `0.2.0`.

### 3.0.0

#### Breaking changes

- CocoaPods distribution is no longer supported; use Swift Package Manager.
- The SDK uses NICardManagementSDKCore 0.1.1 through Swift Package Manager.

The XCFramework includes iOS device and simulator slices and debug symbols.

### 2.2.0

iOS UI 2.2.0 — SPM dependency on Core `0.1.1`. Programmatic API: see Core README.
