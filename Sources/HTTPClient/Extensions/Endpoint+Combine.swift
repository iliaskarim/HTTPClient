#if canImport(Combine)
import Combine
import Foundation

public extension Endpoint where Response: Decodable {
  /// Obtain a publisher that executes the request and emits the decoded
  /// response body.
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
  /// - Returns: A publisher that emits the decoded response body or fails with
  ///   ``HTTPError`` if the status code is non-2xx, ``URLError`` for transport
  ///   failures, a decoding error if the response body cannot be decoded as the
  ///   expected type, or any error thrown from ``httpBody()``.
  func responsePublisher(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) -> AnyPublisher<Response, Error> {
    httpResponsePublisher(using: session, bearerToken: bearerToken)
      .map(\.body)
      .eraseToAnyPublisher()
  }

  /// Obtain a publisher that emits the decoded body together with HTTP
  /// response header fields.
  ///
  /// Same 2xx path as ``responsePublisher(using:bearerToken:)``. Non-2xx fails
  /// with ``HTTPError``.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: A publisher that emits an ``HTTPResponse`` with the decoded
  ///   body and header fields, or fails with ``HTTPError`` if the status code
  ///   is non-2xx, ``URLError`` for transport failures, a decoding error if
  ///   the response body cannot be decoded as the expected type, or any error
  ///   thrown from ``httpBody()``.
  func httpResponsePublisher(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) -> AnyPublisher<HTTPResponse<Response>, Error> {
    responseDataAndHTTPHeaderFieldsPublisher(using: session, bearerToken: bearerToken)
      .tryMap { data, httpHeaderFields in
        try HTTPResponse(
          body: decoder.decode(Response.self, from: data),
          httpHeaderFields: httpHeaderFields
        )
      }
      .eraseToAnyPublisher()
  }
}

public extension Endpoint where Response == Data {
  /// Obtain a publisher that executes the request and emits the raw response
  /// body.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: A publisher that emits the response body data or fails with
  ///   ``HTTPError`` if the status code is non-2xx, ``URLError`` for transport
  ///   failures, or any error thrown from ``httpBody()``.
  func responsePublisher(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) -> AnyPublisher<Data, Error> {
    httpResponsePublisher(using: session, bearerToken: bearerToken)
      .map(\.body)
      .eraseToAnyPublisher()
  }

  /// Obtain a publisher that emits the raw body together with HTTP response
  /// header fields.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: A publisher that emits an ``HTTPResponse`` with the response
  ///   body data and header fields, or fails with ``HTTPError`` if the status
  ///   code is non-2xx, ``URLError`` for transport failures, or any error
  ///   thrown from ``httpBody()``.
  func httpResponsePublisher(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) -> AnyPublisher<HTTPResponse<Data>, Error> {
    responseDataAndHTTPHeaderFieldsPublisher(using: session, bearerToken: bearerToken)
      .map { data, httpHeaderFields in
        HTTPResponse(body: data, httpHeaderFields: httpHeaderFields)
      }
      .eraseToAnyPublisher()
  }
}

public extension Endpoint where Response == Void {
  /// Obtain a publisher that executes the request and emits `Void`.
  ///
  /// To treat HTTP 404 as a successful `false`, conform to
  /// ``TreatsNotFoundAsFalse`` instead.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: A publisher that emits `()` or fails with ``HTTPError`` if the
  ///   status code is non-2xx, ``URLError`` for transport failures, or any
  ///   error thrown from ``httpBody()``.
  func responsePublisher(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) -> AnyPublisher<Void, Error> {
    httpResponsePublisher(using: session, bearerToken: bearerToken)
      .map { _ in }
      .eraseToAnyPublisher()
  }

  /// Obtain a publisher that emits HTTP response header fields.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: A publisher that emits an ``HTTPResponse`` with an empty body
  ///   and header fields, or fails with ``HTTPError`` if the status code is
  ///   non-2xx, ``URLError`` for transport failures, or any error thrown from
  ///   ``httpBody()``.
  func httpResponsePublisher(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) -> AnyPublisher<HTTPResponse<Void>, Error> {
    responseDataAndHTTPHeaderFieldsPublisher(using: session, bearerToken: bearerToken)
      .map { _, httpHeaderFields in
        HTTPResponse(body: (), httpHeaderFields: httpHeaderFields)
      }
      .eraseToAnyPublisher()
  }
}

public extension TreatsNotFoundAsFalse {
  /// Obtain a publisher that treats HTTP 404 as a successful negative.
  ///
  /// A 404 is not logged as an error.
  ///
  /// - Parameters:
  ///   - session: The ``URLSession`` to use for the request. Defaults to the
  ///     shared session.
  ///   - bearerToken: An optional bearer token for the `Authorization`
  ///     header.
  /// - Returns: A publisher that emits `true` on 2xx and `false` on 404, or
  ///   fails with ``HTTPError`` for any other non-2xx status, ``URLError`` for
  ///   transport failures, or any error thrown from ``httpBody()``.
  func responsePublisher(
    using session: URLSession = .shared,
    bearerToken: String? = nil
  ) -> AnyPublisher<Bool, Error> {
    Deferred {
      Future<URLRequest, Error> { promise in
        do {
          try promise(.success(self.request(bearerToken: bearerToken)))
        } catch {
          promise(.failure(error))
        }
      }
    }
    .flatMap { request in
      session.dataTaskPublisher(for: request)
        .tryMap { data, response in
          let httpResponse = try handleResponse(
            data: data,
            response: response,
            request: request,
            treatingNotFoundAsSuccess: true
          )
          return httpResponse.statusCode != 404
        }
        .mapError { error in
          Logger.shared.logError(error)
          return error
        }
    }
    .eraseToAnyPublisher()
  }
}

private extension Endpoint {
  /// Ordinary execute path as a publisher: 404 is an ``HTTPError``.
  func responseDataAndHTTPHeaderFieldsPublisher(
    using session: URLSession,
    bearerToken: String?
  ) -> AnyPublisher<(Data, [String: String]), Error> {
    Deferred {
      Future<URLRequest, Error> { promise in
        do {
          try promise(.success(self.request(bearerToken: bearerToken)))
        } catch {
          promise(.failure(error))
        }
      }
    }
    .flatMap { request in
      session.dataTaskPublisher(for: request)
        .tryMap { data, response -> (Data, [String: String]) in
          let httpResponse = try handleResponse(
            data: data,
            response: response,
            request: request,
            treatingNotFoundAsSuccess: false
          )
          return (data, httpResponse.httpHeaderFields)
        }
        .mapError { error in
          Logger.shared.logError(error)
          return error
        }
    }
    .eraseToAnyPublisher()
  }
}
#endif
