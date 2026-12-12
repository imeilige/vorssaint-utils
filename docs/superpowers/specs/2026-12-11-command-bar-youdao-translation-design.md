# Command Bar Youdao Translation

## Goal

Add a built-in `fy <text>` command-bar action that sends the text to Youdao's
Text Translation (NMT) API, displays the returned translation in the command
bar, and copies it on Return. The request is explicit, debounced, cached for
the current command-bar session, and never sends ordinary searches.

## Design

- `YouDaoTranslationSupport` owns pure API rules: v3 `input` truncation,
  SHA-256 signature construction, request decoding, and user-facing error
  mapping.
- `YouDaoTranslationCredentials` reads an app key and secret from a generic
  macOS Keychain item. No credential is stored in source, defaults, logs, or
  command arguments. A small configuration script writes the item for local
  development.
- `YouDaoTranslationService` performs one URLSession request to
  `https://openapi.youdao.com/api`, using `from=auto`, `to=auto`, `strict=false`,
  `signType=v3`, and a fresh UUID salt. It returns only the translation or a
  safe error string.
- `CommandBarTranslationRunner` mirrors the existing script runner: it waits
  for a short quiet period, deduplicates in-flight requests, caches results by
  query, cancels stale work when the bar closes, and publishes on the main
  queue.
- `CommandBarService` recognizes the exact `fy` prefix, keeps the translation
  answer above normal rows, and hides the built-in action when the query is not
  a complete `fy <text>` request. The answer row uses the existing copy-answer
  behavior.

## Errors and limits

Empty input stays in the search list and does not call the network. Missing
credentials, timeout, non-zero API error codes, malformed responses, and
network failures become concise answer-row errors; no response body or secret
is logged. The request is capped at 5 seconds and the query is limited to
Youdao's supported request size before sending.

## Validation

Pure helper tests cover input truncation, deterministic signatures, successful
translation decoding, and API error decoding. A focused command-bar test
covers `fy ` parsing and answer-row eligibility. A real short request is used
once to validate the supplied Youdao credentials, followed by the normal app
build and command-bar test suite.
