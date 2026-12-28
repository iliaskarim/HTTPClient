import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Stub HTTP responses for ``URLSession`` tests, keyed by URL path so suites
/// can run without sharing one global status/body.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
  private struct Stub {
    var statusCode: Int
    var body: Data
    var headerFields: [String: String]
  }

  private static let lock = NSLock()

  private nonisolated(unsafe) static var responses: [String: Stub] = [:]

  override class func canInit(with _: URLRequest) -> Bool {
    true
  }

  override class func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    let path = request.url?.path ?? ""
    let stub = Self.lock.withLock { Self.responses[path] }

    let statusCode = stub?.statusCode ?? 200
    let body = stub?.body ?? Data()
    let headerFields = stub?.headerFields ?? ["Content-Type": "application/json"]

    let response = HTTPURLResponse(
      url: request.url!,
      statusCode: statusCode,
      httpVersion: "HTTP/1.1",
      headerFields: headerFields
    )!
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: body)
    client?.urlProtocolDidFinishLoading(self)
  }

  override func stopLoading() {}

  static func setResponse(
    path: String,
    statusCode: Int,
    body: Data = Data(),
    headerFields: [String: String] = ["Content-Type": "application/json"]
  ) {
    lock.withLock {
      responses[path] = Stub(
        statusCode: statusCode,
        body: body,
        headerFields: headerFields
      )
    }
  }
}

extension URLSession {
  static var stub: URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    return .init(configuration: configuration)
  }
}
