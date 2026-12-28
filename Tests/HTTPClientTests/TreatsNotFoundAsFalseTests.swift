import Foundation
import Testing
@testable import HTTPClient

private struct VoidEndpoint: Endpoint {
  let url = URL(string: "https://example.com/resource")!
}

private struct ExistenceEndpoint: Endpoint, TreatsNotFoundAsFalse {
  let url = URL(string: "https://example.com/resource")!
}

@Suite(.serialized)
struct TreatsNotFoundAsFalseTests {
  @Test
  func treatsNotFoundAsFalseReturnsTrueOn2xx() async throws {
    StubURLProtocol.setResponse(path: "/resource", statusCode: 204)
    let exists = try await ExistenceEndpoint().response(using: .stub)
    #expect(exists)
  }

  @Test
  func treatsNotFoundAsFalseReturnsFalseOn404() async throws {
    StubURLProtocol.setResponse(path: "/resource", statusCode: 404)
    let exists = try await ExistenceEndpoint().response(using: .stub)
    #expect(!exists)
  }

  @Test
  func treatsNotFoundAsFalseThrowsOnOtherClientError() async {
    StubURLProtocol.setResponse(path: "/resource", statusCode: 403)
    await #expect(throws: HTTPError<HTTPErrorPayload>.self) {
      _ = try await ExistenceEndpoint().response(using: .stub)
    }
  }

  @Test
  func voidResponseThrowsOn404() async {
    StubURLProtocol.setResponse(path: "/resource", statusCode: 404)
    await #expect(throws: HTTPError<HTTPErrorPayload>.self) {
      try await VoidEndpoint().response(using: .stub)
    }
  }

  @Test
  func treatsNotFoundAsFalsePreservesHTTPErrorStatusCode() async {
    StubURLProtocol.setResponse(path: "/resource", statusCode: 500)
    do {
      _ = try await ExistenceEndpoint().response(using: .stub)
      Issue.record("Expected HTTPError")
    } catch let error as HTTPError<HTTPErrorPayload> {
      #expect(error.statusCode == 500)
    } catch {
      Issue.record("Expected HTTPError, got \(error)")
    }
  }
}
