---
seq: 9
change: add-client-ip-diagnostic
gate: qa
kind: review
round: 1
reviewer: deepseek
verdict: não informado
commit: 3c61acf
date: 2027-01-02
---
- **Order assumption is unverified.** `DEFAULT_FILTER_ORDER - 3` is a guess about where `ForwardedHeaderFilter` sits. If it's registered via `@Bean`/`FilterRegistrationBean` with a different order, or if Spring Boot's `server.forward-headers-strategy` is `NATIVE` (Tomcat `RemoteIpValve`), the filter runs *after* the rewrite and logs nothing useful. The IT only proves the current config; a config change silently breaks the diagnostic with no test failure.

- **`original()` unwrapping is fragile.** It walks wrappers until it finds a non-wrapper request, but `ForwardedHeaderFilter`'s wrapper may not expose the original via `getRequest()` in all Spring versions, and other wrappers (security, session) can sit in between. If unwrapping fails, you log the *rewritten* headers and the whole point is lost — silently.

- **Token comparison leaks timing/length info and is not constant-time in practice.** `MessageDigest.isEqual` is constant-time only for equal-length arrays; length mismatch short-circuits. Minor, but the token is a shared secret in a header that will be logged by any upstream proxy/CDN access log — the "temporary" probe token becomes a permanent credential in third-party logs.

- **`limpar` redacts the token but not other secrets.** `path` is logged via `uriParaLog`; the test URL contains `token-do-convite`. If `uriParaLog` doesn't strip path segments, invite tokens land in logs. Also `X-Forwarded-*` values from untrusted clients are logged verbatim (up to 500 chars × 10 × 9 headers ≈ 45KB per request) — a log-flooding/DoS vector for anyone who learns the token.

- **No rate limit or kill switch on the diagnostic itself.** Anyone with the token can generate unbounded log volume; the "temporary" filter has no expiry, no feature flag beyond an empty token, and no removal ticket enforcement.

- **Test asserts `remoteEfetivo=203.0.113.7`** — this bakes in the assumption that `ForwardedHeaderFilter` picks the *first* XFF entry. Behavior differs across Spring versions and `forward-headers-strategy` settings; the test will pass locally and mislead in prod.

VERDICT: NOT READY — filter ordering and wrapper-unwrapping assumptions are unverified and fail silently; token/secret leakage into logs and unbounded log volume are unaddressed.
