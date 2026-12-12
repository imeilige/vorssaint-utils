# Command Bar Youdao Translation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a secure, debounced `fy <text>` command-bar translation action backed by Youdao Text Translation (NMT).

**Architecture:** Keep API signing/decoding pure and tested, isolate Keychain access and URLSession transport in a service, and integrate a session-scoped runner plus answer row into the existing command-bar search path. Credentials are configured outside source control through a Keychain helper.

**Tech Stack:** Swift/AppKit, Foundation URLSession and Security Keychain APIs, existing command-bar runner/catalog, repository `build.sh --test` harness.

---

### Task 1: Add pure Youdao API helpers and tests

**Files:**
- Create: `Sources/Vorssaint/Services/CommandBar/YouDaoTranslationSupport.swift`
- Create: `Tests/YouDaoTranslationTests.swift`

- [x] Write tests for input truncation, v3 SHA-256 signing, success decoding, and error decoding.
- [x] Run the focused test harness and verify the new tests fail because the helper is absent.
- [x] Implement pure helpers with no network or Keychain dependency.
- [x] Run the focused test harness again and verify the tests pass.

### Task 2: Add secure credentials and network transport

**Files:**
- Create: `Sources/Vorssaint/Services/CommandBar/YouDaoTranslationCredentials.swift`
- Create: `Sources/Vorssaint/Services/CommandBar/YouDaoTranslationService.swift`
- Create: `Tools/configure-youdao-translation.sh`

- [x] Add generic Keychain load/save/delete under a stable service/account pair.
- [x] Add URLSession POST transport with fresh salt, UTC timestamp, v3 signature, timeout, and safe error mapping.
- [x] Add a configuration script that accepts app key and secret without printing the secret.
- [x] Compile the production sources and run a short real request using the local Keychain item.

### Task 3: Integrate the `fy` command-bar runner

**Files:**
- Create: `Sources/Vorssaint/Services/CommandBar/CommandBarTranslationRunner.swift`
- Modify: `Sources/Vorssaint/Services/CommandBar/CommandBarCatalog.swift`
- Modify: `Sources/Vorssaint/Services/CommandBar/CommandBarService.swift`
- Modify: `Tests/CommandBarFeatureTests.swift`

- [x] Add a failing parsing/eligibility test for exact `fy <text>` queries.
- [x] Implement the runner's quiet-period scheduling, in-flight deduplication, session reset, and cached answer behavior.
- [x] Add a copyable translation answer entry and wire it into normal search ranking ahead of ordinary rows.
- [x] Run the focused command-bar tests and verify the new behavior passes.

### Task 4: Document setup and validate the application

**Files:**
- Modify: `README.md`
- Modify: `docs/TROUBLESHOOTING.md`

- [x] Document Keychain setup, `fy <text>` usage, privacy behavior, and API billing/limits.
- [x] Run `./build.sh --test-suite=command-bar` (or the repository's exact suite name), `./build.sh`, and `./Tools/make-dmg.sh`.
- [x] Verify no credential-bearing file is tracked and report the generated DMG.

Validation: 1548 command-bar checks passed; real Keychain-backed API request returned `hello → 你好`; app build, deep/strict signature check, packaging, DMG checksum and diff whitespace checks passed. No installation, commit or push was performed. Final GUI acceptance remains pending.
