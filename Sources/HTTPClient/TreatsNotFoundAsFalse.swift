/// An ``Endpoint`` that treats HTTP 404 as a successful negative (`false`).
///
/// Conforming types must use ``Endpoint/Response`` of `Void`. Use this for
/// existence checks and idempotent deletes where the server uses 404 to mean
/// “already absent.” A 404 is not logged as an error.
///
/// ``response(using:bearerToken:)`` returns `true` on 2xx and `false` on 404.
/// On a concrete conforming type, `response()` resolves to the Bool overload
/// (a discarded result is only an unused-result warning, and 404 returns
/// false). Code that only sees a generic `Endpoint where Response == Void`
/// calls the Void overload, where a 404 throws ``HTTPError``, because
/// protocol extension methods are statically dispatched.
public protocol TreatsNotFoundAsFalse: Endpoint where Response == Void {}
