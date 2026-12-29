import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Stub HTTP responses for ``URLSession`` tests.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
  private struct Stub {
    var statusCode: Int
    var body: Data
  }

  private static let lock = NSLock()

  private nonisolated(unsafe) static var stub = Stub(statusCode: 200, body: Data())

  override class func canInit(with _: URLRequest) -> Bool {
    true
  }

  override class func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    let stub = Self.lock.withLock { Self.stub }

    let response = HTTPURLResponse(
      url: request.url!,
      statusCode: stub.statusCode,
      httpVersion: "HTTP/1.1",
      headerFields: ["Content-Type": "application/json"]
    )!
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: stub.body)
    client?.urlProtocolDidFinishLoading(self)
  }

  override func stopLoading() {}

  static func setResponse(statusCode: Int, body: Data = Data()) {
    lock.withLock { stub = Stub(statusCode: statusCode, body: body) }
  }
}

extension URLSession {
  static var stub: URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    return .init(configuration: configuration)
  }
}
