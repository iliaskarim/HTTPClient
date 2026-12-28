import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public extension Endpoint where Response: Decodable {
  /// Execute the request asynchronously and return the decoded response body.
  ///
  /// If the response type conforms to ``CustomDecodable``, any decoding
  /// strategies are automatically applied (e.g., date formatting and key
  /// conversion).
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: The decoded response body on 2xx.
  /// - Throws: ``HTTPError`` if the status code is non-2xx, ``URLError`` for
  ///   transport failures, a decoding error if the response body cannot be
  ///   decoded as the expected type, or any error thrown from ``httpBody()``.
  func response(using session: URLSession = .shared, bearerToken: String? = nil) async throws -> Response {
    try await httpResponse(using: session, bearerToken: bearerToken).body
  }

  /// Execute the request and return the decoded body together with HTTP
  /// response header fields.
  ///
  /// Same 2xx path as ``response(using:bearerToken:)``. Non-2xx throws
  /// ``HTTPError``.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: An ``HTTPResponse`` with the decoded body and header fields.
  /// - Throws: ``HTTPError`` if the status code is non-2xx, ``URLError`` for
  ///   transport failures, a decoding error if the response body cannot be
  ///   decoded as the expected type, or any error thrown from ``httpBody()``.
  func httpResponse(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) async throws -> HTTPResponse<Response> {
    let (data, httpHeaderFields) = try await responseDataAndHTTPHeaderFields(
      using: session,
      bearerToken: bearerToken
    )
    return try HTTPResponse(
      body: decoder.decode(Response.self, from: data),
      httpHeaderFields: httpHeaderFields
    )
  }
}

public extension Endpoint where Response == Data {
  /// Execute the request asynchronously and return the raw response body.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: The response body data on 2xx.
  /// - Throws: ``HTTPError`` if the status code is non-2xx, ``URLError`` for
  ///   transport failures, or any error thrown from ``httpBody()``.
  func response(using session: URLSession = .shared, bearerToken: String? = nil) async throws -> Data {
    try await httpResponse(using: session, bearerToken: bearerToken).body
  }

  /// Execute the request and return the raw body together with HTTP response
  /// header fields.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: An ``HTTPResponse`` with the response body data and header
  ///   fields.
  /// - Throws: ``HTTPError`` if the status code is non-2xx, ``URLError`` for
  ///   transport failures, or any error thrown from ``httpBody()``.
  func httpResponse(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) async throws -> HTTPResponse<Data> {
    let (data, httpHeaderFields) = try await responseDataAndHTTPHeaderFields(
      using: session,
      bearerToken: bearerToken
    )
    return HTTPResponse(body: data, httpHeaderFields: httpHeaderFields)
  }
}

public extension Endpoint where Response == Void {
  /// Execute the request asynchronously and discard the response body.
  ///
  /// To treat HTTP 404 as a successful `false`, conform to
  /// ``TreatsNotFoundAsFalse`` instead.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Throws: ``HTTPError`` if the status code is non-2xx, ``URLError`` for
  ///   transport failures, or any error thrown from ``httpBody()``.
  func response(using session: URLSession = .shared, bearerToken: String? = nil) async throws {
    _ = try await httpResponse(using: session, bearerToken: bearerToken)
  }

  /// Execute the request and return HTTP response header fields.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: An ``HTTPResponse`` with an empty body and header fields.
  /// - Throws: ``HTTPError`` if the status code is non-2xx, ``URLError`` for
  ///   transport failures, or any error thrown from ``httpBody()``.
  func httpResponse(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) async throws -> HTTPResponse<Void> {
    let (_, httpHeaderFields) = try await responseDataAndHTTPHeaderFields(
      using: session,
      bearerToken: bearerToken
    )
    return HTTPResponse(body: (), httpHeaderFields: httpHeaderFields)
  }
}

public extension TreatsNotFoundAsFalse {
  /// Execute the request, treating HTTP 404 as a successful negative.
  ///
  /// A 404 is not logged as an error.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: `true` on 2xx, `false` on 404.
  /// - Throws: ``HTTPError`` if the status code is non-2xx (except 404),
  ///   ``URLError`` for transport failures, or any error thrown from
  ///   ``httpBody()``.
  func response(using session: URLSession = .shared, bearerToken: String? = nil) async throws -> Bool {
    let request = try request(bearerToken: bearerToken)
    do {
      let (data, response) = try await session.data(for: request)
      let httpResponse = try handleResponse(
        data: data,
        response: response,
        request: request,
        treatingNotFoundAsSuccess: true
      )
      return httpResponse.statusCode != 404
    } catch {
      Logger.shared.logError(error)
      throw error
    }
  }
}

private extension Endpoint {
  /// Ordinary execute path: 404 is an ``HTTPError``.
  func responseDataAndHTTPHeaderFields(
    using session: URLSession,
    bearerToken: String?
  ) async throws -> (Data, [String: String]) {
    let request = try request(bearerToken: bearerToken)
    do {
      let (data, response) = try await session.data(for: request)
      let httpResponse = try handleResponse(
        data: data,
        response: response,
        request: request,
        treatingNotFoundAsSuccess: false
      )
      return (data, httpResponse.httpHeaderFields)
    } catch {
      Logger.shared.logError(error)
      throw error
    }
  }
}
