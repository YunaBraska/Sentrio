import Foundation
@testable import SentrioCore
import XCTest

final class BusyLightRESTServerTests: XCTestCase {
    func test_responseBodyIsFullyDeliveredBeforeConnectionCloses() throws {
        let expectedBody = Data(repeating: 0x41, count: 32 * 1024)
        let server = BusyLightRESTServer { _ in
            BusyLightRESTResponse(
                statusCode: 200,
                contentType: "application/octet-stream",
                body: expectedBody
            )
        }
        defer { server.stop() }

        let port = try start(server)

        let responseReceived = expectation(description: "complete HTTP response")
        let url = try XCTUnwrap(URL(string: "http://127.0.0.1:\(port)/v1/busylight/state"))
        URLSession.shared.dataTask(with: url) { data, response, error in
            XCTAssertNil(error)
            XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 200)
            XCTAssertEqual(data, expectedBody)
            responseReceived.fulfill()
        }.resume()

        wait(for: [responseReceived], timeout: 2)
    }

    func test_crossSiteBrowserRequestIsRejectedBeforeHandling() throws {
        let handlerCalled = expectation(description: "request handler not called")
        handlerCalled.isInverted = true
        let server = BusyLightRESTServer { _ in
            handlerCalled.fulfill()
            return .text(statusCode: 200, body: "changed")
        }
        defer { server.stop() }

        let port = try start(server)

        let responseReceived = expectation(description: "cross-site response")
        let url = try XCTUnwrap(URL(string: "http://127.0.0.1:\(port)/v1/busylight/red"))
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("https://example.com", forHTTPHeaderField: "Origin")
        request.setValue("cross-site", forHTTPHeaderField: "Sec-Fetch-Site")
        request.httpBody = Data("Origin: http://127.0.0.1\r\nSec-Fetch-Site: none".utf8)
        URLSession.shared.dataTask(with: request) { _, response, error in
            XCTAssertNil(error)
            XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 403)
            responseReceived.fulfill()
        }.resume()

        wait(for: [responseReceived, handlerCalled], timeout: 0.3)
    }

    func test_simultaneousListenersUseDistinctPorts() throws {
        let first = BusyLightRESTServer { _ in .text(statusCode: 200, body: "first") }
        let second = BusyLightRESTServer { _ in .text(statusCode: 200, body: "second") }
        defer {
            first.stop()
            second.stop()
        }
        let firstPort = try start(first)
        let secondPort = try start(second)
        XCTAssertNotEqual(firstPort, secondPort)
    }

    private func start(_ server: BusyLightRESTServer) throws -> UInt16 {
        let ready = expectation(description: "REST server ready")
        server.onStateChange = { running, error in
            XCTAssertNil(error)
            if running || error != nil { ready.fulfill() }
        }
        server.start(on: .any)
        wait(for: [ready], timeout: 2)
        let port = try XCTUnwrap(server.boundPort)
        XCTAssertNotEqual(port, 0)
        return port
    }
}
