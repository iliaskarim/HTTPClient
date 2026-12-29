import Foundation

/// A structured error type for HTTP endpoint responses.
///
/// Thrown for a non-2xx status. ``Payload`` is that endpoint's
/// ``Endpoint/FailurePayload``, decoded from the response body. If the body
/// does not match ``Payload``, ``payload`` is `nil`. ``statusCode`` is still
/// set.
///
/// ``errorDescription`` uses the payload when it conforms to
/// ``Foundation/LocalizedError`` and supplies a description; otherwise it is
/// `"HTTP \(statusCode)"` (for example `"HTTP 404"`).
public struct HTTPError<Payload: Decodable & Sendable>: HTTPFailure, LocalizedError, Sendable {
  /// The decoded error payload, if the response body was valid JSON with the
  /// expected schema, or `nil` if decoding failed.
  public let payload: Payload?

  /// The HTTP status code of the error response.
  public let statusCode: Int

  /// A technical description of the error.
  ///
  /// Defers to ``payload`` when it is a ``Foundation/LocalizedError`` with a
  /// non-nil ``Foundation/LocalizedError/errorDescription``. Otherwise
  /// `"HTTP \(statusCode)"`. The text is untranslated.
  public var errorDescription: String? {
    (payload as? LocalizedError)?.errorDescription ?? "HTTP \(statusCode)"
  }
}
