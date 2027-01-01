This is a Blood package (`package.blood` + `.blood` files), package and namespace `fetch`.
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## Skills

Follow the `zen-of-projects` Skill (its "Blood Projects" section); this file records only project facts and exceptions. For the Blood language, follow the `blood` Skill; for design, domain modeling, effects and testing strategy, follow `zen-of-james`. They come from the `skills` and `blood-skill` MCP servers (in `.mcp.json` and `.kiro/settings/mcp.json`). Read the relevant ones before working.

## Layout

- `fetch.blood`: `fetch.Config`, `fetch.get`, `fetch.check_url`, `fetch.Response`, `fetch.Error`, the TLS 1.2 fallback, and the `fetch.Client` service.
- `tls12.blood`: `fetch.Tls12`, a sans-I/O TLS 1.2 client. `tls12_layer.blood`: `fetch.Tls12.Live`, it as `pkg/http`'s `http.Tls`.
- `fetch_tests.blood`: a local site on a loopback port (`allow_private: true`).
- `tls12_unit_tests.blood`: the TLS 1.2 client without a network.
- `tls12_tests.blood`: OpenSSL servers built from `tools/tls12` in Docker, and the bit-flipping proxy; returns early without a daemon.

## Rules

- No address that isn't global is reached unless `allow_private` is set, on any hop: `pkg/http` dials every connection, TLS 1.2 ones too.
- `fetch.Tls12` refuses what it doesn't understand: a message, extension, suite, scheme or record that isn't expected is fatal. Every change to it adds a test that a server can't get it wrong unnoticed, and the bit-flipping test must stay green.
- Never add RSA key exchange, CBC, finite-field DHE, compression, resumption or renegotiation, or drop the EMS, secure renegotiation or downgrade-mark checks.
- Every README code example has a matching test in `readme_tests.blood`.
- Keep `blood lint` free of findings in this package (findings in dependencies are theirs).

## Exceptions

What stays ours although Blood has something near it (checked against Blood 0.0.29's `std.sig` and `pkg.sig`):

- `fetch.Tls12`: Blood's TLS (`pkg/tls`, `http.tls.Live`) speaks only TLS 1.3. It uses `pkg/tls`'s `Alert`, `RecordKind`, `Group`, `CertError.alert`, chain and signature checks, and `std.crypto`'s hashes, HMAC and AEADs.
- `fetch.tls12_prf`: `std.crypto` has HKDF (TLS 1.3) but not the TLS 1.2 PRF.
- `fetch.TLS12_SUITES` and `TLS12_SCHEMES` stay `u16` code points: `tls.CipherSuite` has only TLS 1.3 suites, and `tls.SigScheme` lacks RSA PKCS #1 v1.5 (0x0401, 0x0501, 0x0601).
- `fetch.TLS12_GROUPS` and `tls12_group`, not `tls.GROUPS` and `tls.Group.from_code`: they're the same three groups in 0.0.29, but `pkg/tls`'s list is what TLS 1.3 negotiates and may gain groups TLS 1.2 has no ECDHE for; a server's group must be one offered here.
- The `Rd` cursor in `tls12.blood`: `std.bytes.Reader` has no 24-bit read and gives `Option`, where each read must fail with a decode alert naming the message.
- Record and handshake-message framing in `fetch.Tls12.feed_records` and `on_record`, not `tls.record_frame` and `tls.handshake_ready`: those follow TLS 1.3 (they ignore the record version, which TLS 1.2 requires to be 0x0303, size a record by its type rather than by whether it's protected, and cap a message at `HANDSHAKE_MAX_LEN`), and fail with `tls.RuleBroken` rather than the alert and message this client reports.
- `fetch.get` follows redirects itself, not with `http.Client.Redirects`: every hop is dialed with its own deadline share and may fall back to TLS 1.2. It uses `http.resolve_location`.
- `fetch.check_url`'s own checks say why a URL is refused (not http or https, credentials, no host). `http.parse_url` refuses the same URLs (checked in 0.0.29), but its `http.BadUrl` has no reason, and `readme_tests.blood` asserts one. `std.url.parse` follows WHATWG (`http:///x` gets host `x`, `http://@a.com` an empty userinfo), so its fields can't give those reasons either.
- `fetch.needs_older_tls` reads a TLS 1.3 alert from `http.RequestError.Tls`'s `detail` text (`code: N`): `pkg/http` passes only `TlsErrorKind` and the text, not the `tls.Alert`.

## Hostile input

Adversarial review 2026-12-28 (no findings; read `fetch.blood` and the `tls12.blood` limits). What the next change must keep:

- Every hop is checked for a non-global address as it's dialed, IPv4 and IPv6 (`pkg/http` dials both since Blood 0.0.29), TLS 1.2 included; a redirect is re-checked, and `check_url` refuses credentials and non-ASCII or control bytes.
- Bounds: the body (`max_bytes`, read with `max_bytes + 1`), the whole fetch (`timeout_ms`, shared by a TLS 1.2 retry), redirects, and in `fetch.Tls12` a record (16,384 plain, 18,432 sealed), a handshake message (65,536), the server's flight (262,144) and certificates (16).
- The remembered TLS 1.2 hosts are capped at 1,000.
- Still open: none known.

## Maintenance routine

`.factory/MAINTENANCE.md`, run by a scheduled routine.
