import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

extension HTTPURLResponse {
  /// Whether the response indicates success.
  ///
  /// Returns `true` if the status code is in the 2xx range, `false` otherwise.
  var isOK: Bool {
    (200 ..< 300).contains(statusCode)
  }

  /// Response header fields as strings.
  ///
  /// Built from ``allHeaderFields``. Keys keep the casing the server sent.
  /// Duplicate names keep the last value.
  var httpHeaderFields: [String: String] {
    Dictionary(
      allHeaderFields.compactMap { key, value -> (String, String)? in
        (key as? String).map { key in
          (key, String(describing: value))
        }
      },
      uniquingKeysWith: { _, last in last }
    )
  }
}
