import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import HTTPClient

private struct Page: Decodable {
  var items: [Int]
}

private struct PageEndpoint: ComponentEndpoint {
  typealias Response = Page

  var urlHost: String {
    "example.com"
  }

  var urlPath: String {
    "/notifications"
  }
}

@Suite(.serialized)
struct HTTPResponseTests {
  @Test
  func httpResponseReturnsBodyAndHeaderFieldsOn2xx() async throws {
    let link = "<https://api.github.com/notifications?page=42>; rel=\"last\""
    StubURLProtocol.setResponse(
      path: "/notifications",
      statusCode: 200,
      body: Data(#"{"items":[1]}"#.utf8),
      headerFields: [
        "Link": link,
        "X-Poll-Interval": "60"
      ]
    )

    let (page, response) = try await PageEndpoint().httpResponse(using: .stub)

    #expect(page.items == [1])
    #expect(response.value(forHTTPHeaderField: "Link") == link)
    #expect(response.value(forHTTPHeaderField: "X-Poll-Interval") == "60")
  }

  @Test
  func httpResponseHeaderLookupIsCaseInsensitive() async throws {
    let link = "<https://example.com/notifications?page=2>; rel=\"next\""
    StubURLProtocol.setResponse(
      path: "/notifications",
      statusCode: 200,
      body: Data(#"{"items":[1]}"#.utf8),
      headerFields: ["link": link]
    )

    let (_, response) = try await PageEndpoint().httpResponse(using: .stub)

    #expect(response.value(forHTTPHeaderField: "Link") == link)
  }

  @Test
  func responseStillReturnsBodyOnly() async throws {
    StubURLProtocol.setResponse(
      path: "/notifications",
      statusCode: 200,
      body: Data(#"{"items":[1]}"#.utf8),
      headerFields: ["Link": "<https://example.com>; rel=\"last\""]
    )

    let page = try await PageEndpoint().response(using: .stub)

    #expect(page.items == [1])
  }

  @Test
  func httpResponseThrowsOn404() async {
    StubURLProtocol.setResponse(
      path: "/notifications",
      statusCode: 404,
      body: Data(#"{"items":[]}"#.utf8)
    )
    await #expect(throws: HTTPError<HTTPErrorPayload>.self) {
      _ = try await PageEndpoint().httpResponse(using: .stub)
    }
  }
}
