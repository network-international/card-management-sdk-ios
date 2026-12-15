//
//  SettingsViewModel.swift
//  CardManagementSDKSwiftSample
//
//  Created by Aleksei Kiselev on 17.11.2023.
//

import Foundation
import NICardManagementSDK
import os

final class AdditionalDemoHeadersProvider: NICardManagementExtraHeaders {
    func additionalNetworkHeaders() -> [String: String] {
        return ["customField": "customValue"]
    }
}

final class SettingsViewModel {
    let settingsProvider: SettingsProvider
    
    init(settingsProvider: SettingsProvider) {
        self.settingsProvider = settingsProvider
    }
    
    func updateSettings(_ settings: SettingsModel) {
        settingsProvider.updateSettings(settings)
    }
}



extension SettingsModel {
    func makeStaticTokenFetcher(_ token: String) -> NICardManagementTokenFetchable {
        TokenFetcherFactory.makeSimpleWrapper(tokenValue: token)
    }
    
    func makeDemoTokenFetcher(tokenUrl: String, clientId: String, clientSecret: String) -> NICardManagementTokenFetchable {
        TokenFetcherFactory.makeDemoClient(
            urlString: tokenUrl,
            credentials: .init(
                clientId: clientId,
                clientSecret: clientSecret
            )
        )
    }
    
    func buildSdk() -> NICardManagementAPI {
        let tokenFetcher: NICardManagementTokenFetchable
        switch self.credentials {
        case let .staticToken(token):
            tokenFetcher = makeStaticTokenFetcher(token)
        case let .demoTokenFetcher(values):
            tokenFetcher = makeDemoTokenFetcher(tokenUrl: values.tokenUrl, clientId: values.clientId, clientSecret: values.clientSecret)
        }
        
        return NICardManagementAPI(
            rootUrl: connection.baseUrl,
            cardIdentifierId: cardIdentifier.Id,
            cardIdentifierType: cardIdentifier.type,
            bankCode: connection.bankCode,
            tokenFetchable: tokenFetcher,
            // pass nil if there are no needs in extra headers
            extraHeadersProvider: AdditionalDemoHeadersProvider(),
            // pass nil or add logger for debugging, like NICardManagementLogging()
            logger: NICardManagementLogging()
        )
    }
}
/* Logger example */
struct NICardManagementLogging: NICardManagementLogger {
    func logNICardManagementMessage(_ message: String) {
        guard ProcessInfo.processInfo.environment["NI_PERF_ENABLED"] == "1" else {
            print(message)
            return
        }

        let event = CardDetailsPerformanceTiming.recordCoreLog(message)
        os_log(
            "NICardManagement performance phase=%{public}@ unique-reference-code=%{public}@ status-code=%{public}@",
            event.classification,
            event.referenceCode,
            event.statusCode
        )
    }

}

private extension String {
    var referenceCodeForPerformanceLog: String {
        guard
            let range = range(
                of: #"(?m)^Reference code:\s*([^\r\n]+)$"#,
                options: .regularExpression
            )
        else {
            return "not-present"
        }
        return self[range]
            .split(separator: ":", maxSplits: 1, omittingEmptySubsequences: true)
            .last?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "not-present"
    }

    var statusCodeForPerformanceLog: String {
        guard
            let range = range(
                of: #"(?m)^status code:\s*(\d+)"#,
                options: .regularExpression
            )
        else {
            return "not-present"
        }
        return self[range]
            .split(separator: ":", maxSplits: 1, omittingEmptySubsequences: true)
            .last?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "not-present"
    }
}

enum CardDetailsPerformanceTiming {
    enum LogEvent {
        case request
        case response
        case ignored

        static func classify(_ message: String) -> Self {
            let normalized = message.lowercased()
            let isResponse = ["response", "statuscode", "status code", "response fields"]
                .contains(where: normalized.contains)
                || normalized.contains("server request error")
                || normalized.contains("sdk parsing error")
            if isResponse {
                return .response
            }

            let isRequest = ["request", "urlrequest", "httpmethod", "http method", "rooturl", "endpoint"]
                .contains(where: normalized.contains)
                || normalized.contains("url:")
            return isRequest ? .request : .ignored
        }
    }

    private static let log = OSLog(
        subsystem: "ae.network.nicardmanagementsdk.sample",
        category: "performance"
    )
    private static let lock = NSLock()
    private static var flowStarted = false
    private static var networkSignpostID: OSSignpostID?
    private static var activeReferenceCode = "not-present"
    private static var latestStatusCode = "not-present"

    static func beginFlow() {
        lock.lock()
        defer { lock.unlock() }

        flowStarted = true
        networkSignpostID = nil
        activeReferenceCode = "not-present"
        latestStatusCode = "not-present"
    }

    @discardableResult
    static func recordCoreLog(_ message: String) -> (
        classification: String,
        referenceCode: String,
        statusCode: String
    ) {
        lock.lock()
        defer { lock.unlock() }

        guard flowStarted else {
            return ("outside-flow", "not-present", "not-present")
        }

        let parsedReferenceCode = message.referenceCodeForPerformanceLog
        if parsedReferenceCode != "not-present" {
            activeReferenceCode = parsedReferenceCode
        }
        let statusCode = message.statusCodeForPerformanceLog
        if statusCode != "not-present" {
            latestStatusCode = statusCode
        }

        switch LogEvent.classify(message) {
        case .request where networkSignpostID == nil:
            let identifier = OSSignpostID(log: log)
            networkSignpostID = identifier
            os_signpost(.begin, log: log, name: "card-details.network.request", signpostID: identifier)
            return ("request", activeReferenceCode, statusCode)
        case .response:
            guard let identifier = networkSignpostID else {
                return ("response-without-request", activeReferenceCode, statusCode)
            }
            os_signpost(.end, log: log, name: "card-details.network.request", signpostID: identifier)
            networkSignpostID = nil
            let processingID = OSSignpostID(log: log)
            os_signpost(.begin, log: log, name: "card-details.result.processing", signpostID: processingID)
            processingSignpostID = processingID
            return ("response", activeReferenceCode, statusCode)
        case .request, .ignored:
            return ("ignored", activeReferenceCode, statusCode)
        }
    }

    private static var processingSignpostID: OSSignpostID?

    static func completeProcessing() {
        lock.lock()
        defer { lock.unlock() }

        if let identifier = processingSignpostID {
            os_signpost(.end, log: log, name: "card-details.result.processing", signpostID: identifier)
            processingSignpostID = nil
        } else if let identifier = networkSignpostID {
            os_signpost(.end, log: log, name: "card-details.network.request", signpostID: identifier)
            networkSignpostID = nil
        }
        flowStarted = false
        activeReferenceCode = "not-present"
        latestStatusCode = "not-present"
    }

    static var statusCode: String {
        lock.lock()
        defer { lock.unlock() }
        return latestStatusCode
    }
}
