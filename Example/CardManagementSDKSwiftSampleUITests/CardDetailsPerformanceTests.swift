import XCTest

final class CardDetailsPerformanceTests: XCTestCase {
    private var app: XCUIApplication!
    private var configuration: PerformanceConfiguration!

    override func setUpWithError() throws {
        try super.setUpWithError()
        continueAfterFailure = false
        configuration = try PerformanceConfiguration.fromEnvironment()
        app = XCUIApplication()
        app.launchEnvironment = [
            "NI_PERF_ENABLED": "1",
            "NI_PERF_CONFIG_BASE64": configuration.encoded,
        ]
    }

    func testColdLaunchAndFirstViewCardDetails() {
        let options = XCTMeasureOptions()
        options.iterationCount = configuration.coldIterations

        measure(
            metrics: [
                XCTApplicationLaunchMetric(waitUntilResponsive: true),
                XCTOSSignpostMetric(
                    subsystem: "ae.network.nicardmanagementsdk.sample",
                    category: "performance",
                    name: "view-card-details"
                ),
                metric(name: "card-details.request.prepare"),
                metric(name: "card-details.network.request"),
                metric(name: "card-details.result.processing"),
                XCTCPUMetric(application: app),
                XCTMemoryMetric(application: app),
            ],
            options: options
        ) {
            launchAndWaitForHome()
            openAndWaitForCardDetails()
            app.terminate()
        }
    }

    func testWarmLaunchAndFirstViewCardDetails() {
        launchAndWaitForHome()
        app.terminate()

        let options = XCTMeasureOptions()
        options.iterationCount = configuration.warmIterations

        measure(
            metrics: [
                XCTApplicationLaunchMetric(waitUntilResponsive: true),
                XCTOSSignpostMetric(
                    subsystem: "ae.network.nicardmanagementsdk.sample",
                    category: "performance",
                    name: "view-card-details"
                ),
                metric(name: "card-details.request.prepare"),
                metric(name: "card-details.network.request"),
                metric(name: "card-details.result.processing"),
                XCTCPUMetric(application: app),
                XCTMemoryMetric(application: app),
            ],
            options: options
        ) {
            launchAndWaitForHome()
            openAndWaitForCardDetails()
            app.terminate()
        }
    }

    func testSubsequentViewCardDetailsInRunningApplication() {
        launchAndWaitForHome()
        openAndWaitForCardDetails()

        let options = XCTMeasureOptions()
        options.iterationCount = configuration.warmIterations

        measure(
            metrics: [
                XCTClockMetric(),
                XCTOSSignpostMetric(
                    subsystem: "ae.network.nicardmanagementsdk.sample",
                    category: "performance",
                    name: "view-card-details"
                ),
                metric(name: "card-details.request.prepare"),
                metric(name: "card-details.network.request"),
                metric(name: "card-details.result.processing"),
                XCTCPUMetric(application: app),
                XCTMemoryMetric(application: app),
            ],
            options: options
        ) {
            openAndWaitForCardDetails()
        }
    }

    private func launchAndWaitForHome() {
        app.launch()
        XCTAssertTrue(
            app.buttons[Accessibility.cardDetailsTrigger].waitForExistence(timeout: 30),
            "Sample home screen did not become ready"
        )
    }

    private func openAndWaitForCardDetails() {
        let trigger = app.buttons[Accessibility.cardDetailsTrigger]
        XCTAssertTrue(trigger.waitForExistence(timeout: 30), "View card details trigger is unavailable")
        trigger.tap()

        let view = app.otherElements[Accessibility.cardDetailsView]
        XCTAssertTrue(view.waitForExistence(timeout: 5), "Card details view did not appear")
        let completed = NSCompoundPredicate(orPredicateWithSubpredicates: [
            NSPredicate(format: "value == %@", Accessibility.cardDetailsReadyValue),
            NSPredicate(format: "value BEGINSWITH %@", "error-"),
        ])
        XCTAssertTrue(
            view.waitForPredicate(completed, timeout: 30),
            "Card details request did not complete"
        )
        let result = view.value as? String
        XCTAssertEqual(result, Accessibility.cardDetailsReadyValue, "Card details result: \(result ?? "unknown")")
    }

    private enum Accessibility {
        static let cardDetailsTrigger = "performance.card-details.trigger"
        static let cardDetailsView = "performance.card-details.view"
        static let cardDetailsReadyValue = "ready"
    }

    private func metric(name: String) -> XCTOSSignpostMetric {
        XCTOSSignpostMetric(
            subsystem: "ae.network.nicardmanagementsdk.sample",
            category: "performance",
            name: name
        )
    }
}

private struct PerformanceConfiguration {
    let encoded: String
    let coldIterations: Int
    let warmIterations: Int

    static func fromEnvironment() throws -> Self {
        let environment = ProcessInfo.processInfo.environment
        guard
            let encoded = environment["NI_PERF_CONFIG_BASE64"],
            let data = Data(base64Encoded: encoded),
            let configuration = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            throw ConfigurationError.invalidPayload
        }

        for key in ["rootUrl", "bankCode", "cardIdentifierId", "cardIdentifierType"] {
            guard
                let value = configuration[key] as? String,
                !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else {
                throw ConfigurationError.missingValue(key)
            }
        }

        let hasStaticToken = (configuration["token"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .isEmpty == false
        let hasClientCredentials = ["tokenUrl", "clientId", "clientSecret"].allSatisfy { key in
            guard let value = configuration[key] as? String else {
                return false
            }
            return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        guard hasStaticToken || hasClientCredentials else {
            throw ConfigurationError.missingCredentials
        }

        return Self(
            encoded: encoded,
            coldIterations: max(configuration["coldIterations"] as? Int ?? 3, 1),
            warmIterations: max(configuration["warmIterations"] as? Int ?? 5, 1)
        )
    }

    private enum ConfigurationError: LocalizedError {
        case invalidPayload
        case missingValue(String)
        case missingCredentials

        var errorDescription: String? {
            switch self {
            case .invalidPayload:
                return "NI_PERF_CONFIG_BASE64 is missing or invalid"
            case .missingValue(let key):
                return "Performance configuration is missing '\(key)'"
            case .missingCredentials:
                return "Performance configuration requires 'token' or token URL/client credentials"
            }
        }
    }
}

private extension XCUIElement {
    func waitForPredicate(_ predicate: NSPredicate, timeout: TimeInterval) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
