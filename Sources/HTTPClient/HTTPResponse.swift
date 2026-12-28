/// A 2xx HTTP response: decoded body and header fields.
///
/// Unlike Foundation's `HTTPURLResponse`, this type does not carry status,
/// URL, or method. Status is already validated; non-2xx throws ``HTTPError``.
///
/// Keys keep the casing the server sent. Duplicate names keep the last value.
public struct HTTPResponse<Body> {
  /// The decoded response body.
  public let body: Body

  /// Header fields from the HTTP response (`Link`, and so on).
  public let httpHeaderFields: [String: String]

  /// Creates a response from a decoded body and header fields.
  ///
  /// - Parameters:
  ///   - body: The decoded response body.
  ///   - httpHeaderFields: Header fields from the HTTP response.
  public init(body: Body, httpHeaderFields: [String: String]) {
    self.body = body
    self.httpHeaderFields = httpHeaderFields
  }
}

extension HTTPResponse: Sendable where Body: Sendable {}
