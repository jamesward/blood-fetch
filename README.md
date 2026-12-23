# blood-fetch

Fetching URLs that someone else chose (a feed, a link preview, a webhook target) with
[Blood](https://github.com/anomalyco/blood), without letting them aim your server at itself or
your network. Package and namespace `fetch`.

> Blood is pre-alpha, and so is this library.

```blood
provide { fetch.Client = fetch.Client.Live(fetch.Config { user_agent: "myapp/1.0" }) } {
    let r = fetch.Client.get("https://example.com/feed.xml")?
    let text = r.text()     // the body; r.body has the bytes
    let url = r.url         // where it ended up, after redirects
}
```

## What it refuses

- Schemes other than `http` and `https` (`https` alone with `allow_http: false`), URLs with
  credentials (`https://user:pass@host/`), and anything that isn't an absolute URL.
  `fetch.check_url(text)` applies these rules alone.
- Hosts that resolve to loopback, private, link-local, shared (`100.64.0.0/10`) or other
  non-global addresses, on every hop, checked on the address connected to, so DNS rebinding
  between check and connect doesn't get through. `allow_private: true` turns this off, for tests.
- More than `max_redirects` redirects (5), bodies over `max_bytes` (5 MiB), connections slower
  than `connect_ms` (16 s), and fetches longer than `timeout_ms` (20 s) in all.

A redirect is followed to wherever it points, under the same rules, relative or not. A final
response that isn't a 2xx is an error.

## Errors

`fetch.Error` is `Invalid`, `Blocked`, `Unreachable`, `Status { status }`, `TooLarge` or
`TooManyRedirects`, each naming the URL asked for. `e.message()` says what went wrong in a
sentence, and `e.transient()` whether trying later might help: unreachable, 5xx, or 429.

## TLS 1.2 hosts

Blood's TLS speaks TLS 1.3 alone. When a host refuses that handshake for its version, the hop
is tried again with this package's own TLS 1.2 client, `fetch.Tls12` (`tls12_fallback`, on by
default), plugged into Blood's HTTP client as its TLS (`fetch.Tls12.Live`, an `http.Tls`). The
connection is still dialed and checked by `pkg/http`, so every rule above holds, and redirects,
limits and the response are handled the same way. `Response.tls12` says which way the last hop
went.

`fetch.Tls12` takes the narrowest profile such hosts accept:

- ECDHE over X25519, P-256 or P-384, signed by the certificate's RSA (PKCS #1 v1.5 or PSS),
  ECDSA or Ed25519 key, with AES-GCM or ChaCha20-Poly1305. No RSA key exchange, finite-field
  DHE, CBC or compression.
- The extended master secret (RFC 7627) and secure renegotiation (RFC 5746) are required.
  Renegotiation is refused, and no session is resumed.
- A ServerHello carrying TLS 1.3's downgrade mark (RFC 8446 §4.1.3) is refused, so an attacker
  who blocks TLS 1.3 can't talk a TLS 1.3 server down to TLS 1.2.
- Certificates are checked by `pkg/tls` against the system's roots (`std.sys.TlsRoots`), as
  TLS 1.3 connections are, and a connection closed without `close_notify` is an error.

`fetch.Client.Live` remembers up to 1,000 hosts that needed TLS 1.2, so later fetches of them
skip the TLS 1.3 attempt; one that has since moved to TLS 1.3 is forgotten and read over TLS 1.3.
`fetch.get(config, url, mut hosts)` is the same without the service: pass the list yourself,
and it adds and removes hosts as it learns.

`fetch.Tls12` is new, hand-written TLS, built on `pkg/tls`'s certificate and signature checks
and `std.crypto`'s ciphers, which Blood marks as pre-alpha and unaudited.

## Config

| Field | Default | |
|---|---|---|
| `max_bytes` | 5,242,880 | Largest body read |
| `max_redirects` | 5 | |
| `timeout_ms` | 20,000 | The whole fetch, redirects included |
| `connect_ms` | 16,000 | One connection |
| `allow_http` | `true` | Off: `https` only, redirects too |
| `allow_private` | `false` | Reach non-global addresses: for tests |
| `tls12_fallback` | `true` | Speak TLS 1.2 to hosts that refuse TLS 1.3 |
| `user_agent` | `blood-fetch/0.1` | |
| `accept` | `*/*` | |

Blood's HTTP client (0.0.19) also sends its own `User-Agent: blood` line ahead of
`user_agent`, so a server sees both.

## Testing

```sh
blood test     # a local site, and OpenSSL TLS 1.2 servers in Docker when a daemon answers
blood check && blood lint
```

| File | Covers |
|---|---|
| `fetch_tests.blood` | Bodies, redirects (absolute, relative, loops, none), status errors, size limits, refused addresses, URL rules |
| `tls12_unit_tests.blood` | The PRF against Python's `hmac`, the ClientHello, each ServerHello, record and message a server must be refused for, sealing and opening under each suite with every byte flipped, replay and reordering, signature schemes |
| `tls12_tests.blood` | OpenSSL 3.3 servers (`tools/tls12`): each suite, group and key type, a client certificate request, redirects and errors, the fallback and the return to TLS 1.3, what's refused (no EMS, DHE only, a wrong name, an unknown CA); and a proxy that flips each bit position of the handshake and the response, either way, which must fail the connection |
| `readme_tests.blood` | This README's examples |
