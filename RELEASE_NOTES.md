# iOS Card Management SDK 3.1.0

## Improvements

- Upgrade the SDK to public Core `0.2.0`.
- Add structured, metadata-only Core network observer support for performance diagnostics.
- Support `uniqueReferenceCode` from error responses through the Core error contract.
- Add sample-hosted XCUITest performance coverage for cold, warm, and subsequent card-details flows.
- Keep performance configuration out of tracked files and redact secrets from logs/reports.

## Fixes

- Restore SwiftPM resource lookup for bundled SDK assets.
- Remove hard-coded/expired integration values from the sample application.
- Add a bounded Xcode result finalization wrapper for Xcode 27 test runs.
- Update CI and manual validation for public Core `0.2.0`.
