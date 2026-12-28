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

## Hostile input

Adversarial review 2026-12-28 (no findings; read `fetch.blood` and the `tls12.blood` limits). What the next change must keep:

- Every hop is checked for a non-global address as it's dialed, TLS 1.2 included; a redirect is re-checked, and `check_url` refuses credentials and non-ASCII or control bytes.
- Bounds: the body (`max_bytes`, read with `max_bytes + 1`), the whole fetch (`timeout_ms`, shared by a TLS 1.2 retry), redirects, and in `fetch.Tls12` a record (16,384 plain, 18,432 sealed), a handshake message (65,536), the server's flight (262,144) and certificates (16).
- The remembered TLS 1.2 hosts are capped at 1,000.
- Still open: none known.

## Maintenance routine

`.factory/MAINTENANCE.md`, run by a scheduled routine.
