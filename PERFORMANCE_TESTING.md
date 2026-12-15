# Card details performance tests

The XCUITest target drives the public iOS sample UI and exercises the released
SDK API through the sample app. The UI test bundle is separate from the
`NICardManagementSDK` package product and is not included in the XCFramework.

## Layered test model

Core owns deterministic request-level event tests and redaction. The UI SDK owns
the physical-device user journey: app launch, `view card details`, rendering,
completion, and end-to-end timings. A future UI package release should consume
`NICardManagementNetworkObserver` from Core instead of parsing logger strings;
until that Core release is published, the sample keeps its logger compatibility
adapter.

Do not mix deterministic simulator/fixture data with real integration results.
Use real endpoint runs for client evidence and server correlation; use Core
XCTest/URLProtocol fixtures for fast regression CI.

## Scenarios

- `ColdLaunchAndFirstViewCardDetails`: a new sample process and its first request.
- `WarmLaunchAndFirstViewCardDetails`: relaunch after an earlier process warm-up.
- `SubsequentViewCardDetailsInRunningApplication`: repeated requests in one live process.

The first two scenarios use `XCTApplicationLaunchMetric`. The card-details
phase uses a sample-app `os_signpost` captured as an `XCTOSSignpostMetric`.
XCTest also records CPU, memory, and wall-clock metrics where applicable.

Reports additionally split the visible journey into:

- `card-details.request.prepare`: tap through card-view/UI setup;
- `card-details.network.request`: derived from the first Core logger request
  event through its response/error event;
- `card-details.result.processing`: Core response event through the sample's
  successful/error UI callback.

The performance logger never records the original message, URL, headers, token,
or response body. It emits timing signposts and one server-correlation field:
`unique-reference-code`. Use that value as `msg_id` for server-side investigation;
it does not contain card data or credentials. Performance request logs also
contain the HTTP `status-code`; this is distinct from the SDK callback
`error-code`. For example, HTTP 502 can be accompanied by `errorCode=502`.
For completed SDK errors, the sample also emits a redacted error code/message
pair; URLs, credential-like values, and long numeric sequences are redacted and
messages are capped at 512 characters.

## Prerequisites

Use a stable physical iPhone for client evidence. Simulator results are useful
for functional checks, but are not comparable with physical-device results.
Keep the same device model, iOS version, network, endpoint, and configuration
when comparing runs.

Copy `test-config.example.json` outside the repository and replace its
placeholders. A static token is supported:

```json
{
  "rootUrl": "https://api.example.invalid",
  "bankCode": "BANK",
  "cardIdentifierId": "test-card-id",
  "cardIdentifierType": "EXID",
  "token": "test-token",
  "coldIterations": 3,
  "warmIterations": 5
}
```

Alternatively, omit `token` and provide `tokenUrl`, `clientId`, and
`clientSecret`. Do not commit the real configuration. The repository ignores
`test-config.local.json` and `performance-results/`.

## Run

Simulator:

```bash
./scripts/run-performance-tests.sh \
  /secure/path/test-config.local.json \
  "platform=iOS Simulator,name=iPhone 16 Pro"
```

Optionally add a test identifier as the third argument to diagnose one scenario:

```bash
./scripts/run-performance-tests.sh \
  /secure/path/test-config.local.json \
  "platform=iOS Simulator,name=iPhone 16 Pro" \
  "CardManagementSDKSwiftSampleUITests/CardDetailsPerformanceTests/testColdLaunchAndFirstViewCardDetails"
```

Physical device:

```bash
./scripts/run-performance-tests.sh \
  /secure/path/test-config.local.json \
  "platform=iOS,id=<DEVICE_UDID>"
```

For a physical device, configure normal Xcode signing and provisioning for the
sample application and UI test runner before running the script.

The script uses the `CardManagementSDKSwiftSamplePerformance` shared scheme and
stores an `.xcresult` bundle plus an extracted performance-metrics JSON file in
`performance-results/`.

A missing/malformed configuration, API error, timeout, or missing rendered
card result fails the test. A token, client secret, or card value is not added
to the report.

## Interpreting results

The card-details duration is end-to-end: SDK initialization/processing, network
latency, backend response, and UI rendering are all included. Launch figures and
subsequent in-process figures are separate and must not be averaged together.

No absolute SLA is enforced. Establish a baseline from repeated runs on one
stable device and integration endpoint.
