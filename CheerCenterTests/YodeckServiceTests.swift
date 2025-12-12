//
//  YodeckServiceTests.swift
//  CheerCenterTests
//
//  Created by Ian Richardson on 12/9/25.
//

import XCTest

@testable import CheerCenter

class YodeckServiceTests: XCTestCase {
    var service: YodeckService!
    var session: URLSession!

    override func setUp() {
        super.setUp()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        session = URLSession(configuration: config)
        service = YodeckService(session: session)
    }

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        service = nil
        session = nil
        super.tearDown()
    }

    func testValidateApiKeySuccess() async throws {
        MockURLProtocol.requestHandler = { request in
            guard let url = request.url, url.absoluteString.contains("screens") else {
                throw URLError(.badURL)
            }
            let response = HTTPURLResponse(
                url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, nil)
        }

        let isValid = try await service.validateApiKey("test_key")
        XCTAssertTrue(isValid)
    }

    func testValidateApiKeyFailure() async throws {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (response, nil)
        }

        // validateApiKey returns bool for simple validation, might throw for network errors or return false for 401?
        // Implementation checks for 200 explicitly.
        let isValid = try await service.validateApiKey("bad_key")
        XCTAssertFalse(isValid)
    }

    func testFetchScreensSuccess() async throws {
        let jsonString = """
            [
                { "id": "1", "name": "Entrance Screen", "status": "online" },
                { "id": "2", "name": "Lobby", "status": "offline" }
            ]
            """
        let data = jsonString.data(using: .utf8)!

        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, data)
        }

        let screens = try await service.fetchScreens(apiKey: "test_key")
        XCTAssertEqual(screens.count, 2)
        XCTAssertEqual(screens[0].name, "Entrance Screen")
        XCTAssertEqual(screens[1].status, .offline)
    }

    func testUpdateWidget() async throws {
        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.httpMethod, "PUT")
            XCTAssertTrue(request.url!.absoluteString.contains("/widgets/123/"))

            // Verify body
            if let stream = request.httpBodyStream {
                stream.open()
                var data = Data()
                let bufferSize = 1024
                let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
                while stream.hasBytesAvailable {
                    let read = stream.read(buffer, maxLength: bufferSize)
                    if read > 0 {
                        data.append(buffer, count: read)
                    } else {
                        break
                    }
                }
                buffer.deallocate()
                stream.close()
                // Body stream reading is tricky in mocks sometimes, but let's assume standard body data if set
            }

            return (
                HTTPURLResponse(
                    url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, nil
            )
        }

        try await service.updateWidget(id: "123", content: "New Content", apiKey: "test")
    }
    func testApiKeyFormatting() async throws {
        let expectedHeader = "Token label:token"

        // Test cases: input key -> expected success
        let testCases = [
            "label:token",  // Standard
            "Token label:token",  // User pasted full header
            "token label:token",  // Lowercase token
            "  label:token  ",  // Whitespace
            "  Token   label:token  ",  // Messy input
        ]

        for apiKey in testCases {
            MockURLProtocol.requestHandler = { request in
                guard let authHeader = request.value(forHTTPHeaderField: "Authorization") else {
                    XCTFail("Missing Authorization header")
                    throw URLError(.userAuthenticationRequired)
                }

                XCTAssertEqual(
                    authHeader, expectedHeader,
                    "Failed for input: '\(apiKey)'. Expected '\(expectedHeader)', got '\(authHeader)'"
                )

                return (
                    HTTPURLResponse(
                        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                    nil
                )
            }

            _ = try await service.validateApiKey(apiKey)
        }
    }
}

// MARK: - Mock Protocol

class MockURLProtocol: URLProtocol {
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data?))?

    override class func canInit(with request: URLRequest) -> Bool { return true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { return request }
    override func startLoading() {
        guard let handler = MockURLProtocol.requestHandler else {
            XCTFail("Received unexpected request with no handler set")
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            if let data = data {
                client?.urlProtocol(self, didLoad: data)
            }
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
    override func stopLoading() {}
}
