This is a Blood package (`package.blood` + `.blood` files), package and namespace `fetch`.
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## Layout

- `fetch.blood`: `fetch.Config`, `fetch.get`, `fetch.check_url`, `fetch.Response`, `fetch.Error`, the curl fallback, and the `fetch.Client` service.
- `fetch_tests.blood`: a local site on a loopback port (`allow_private: true`).
- `tls12_tests.blood`: nginx with TLS 1.2 alone, built from `tools/tls12` in Docker; returns early without a daemon.

## Rules

- No address that isn't global is reached unless `allow_private` is set, on any hop, direct or through curl.
- curl never follows a redirect itself and is always pinned (`--resolve`) to an address checked here.
- Any curl exit but 0 is a failure: curl writes its `-w` trailer even when it gives up.
- Every README code example has a matching test in `readme_tests.blood`.
- Keep `blood lint` free of findings in this package (findings in dependencies are theirs).
