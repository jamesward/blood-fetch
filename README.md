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

Blood's TLS speaks TLS 1.3 alone. When a host refuses that handshake for its version, the hop is
fetched with `curl` instead (`curl_fallback`, on by default): the host is resolved here, every
address it has must pass the checks above, and curl is pinned to the first with `--resolve`, so it
connects only where this library checked. curl follows no redirect itself; each hop comes back
here. `curl_ca_file` names a PEM file of CAs for curl to trust instead of the system's.
`Response.via_curl` says which way the last hop went. curl must be on the `PATH`, and the
program needs the `Process` capability.

`fetch.Client.Live` remembers up to 1,000 hosts that needed curl, so later fetches of them go
straight there. `fetch.get(config, url, mut hosts)` is the same without the service: pass the
list of such hosts yourself, and it adds the ones it finds.

## Config

| Field | Default | |
|---|---|---|
| `max_bytes` | 5,242,880 | Largest body read |
| `max_redirects` | 5 | |
| `timeout_ms` | 20,000 | The whole fetch, redirects included |
| `connect_ms` | 16,000 | One connection |
| `allow_http` | `true` | Off: `https` only, redirects too |
| `allow_private` | `false` | Reach non-global addresses: for tests |
| `curl_fallback` | `true` | Fetch TLS 1.2 hosts with curl |
| `curl_ca_file` | `""` | CAs curl trusts, instead of the system's |
| `user_agent` | `blood-fetch/0.1` | |
| `accept` | `*/*` | |

Blood's HTTP client (0.0.19) also sends its own `User-Agent: blood` line ahead of
`user_agent`, so a server sees both. curl sends `user_agent` alone.

## Testing

```sh
blood test     # a local site, and a TLS 1.2 nginx in Docker when a daemon answers
blood check && blood lint
```

| File | Covers |
|---|---|
| `fetch_tests.blood` | Bodies, redirects (absolute, relative, loops, none), status errors, size limits, refused addresses, URL rules |
| `tls12_tests.blood` | nginx with TLS 1.2 alone (`tools/tls12`): curl fallback, redirects and errors through curl, the remembered hosts |
| `readme_tests.blood` | This README's examples |
