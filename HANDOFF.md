# Daily upstream sync

- This repository is the `imeilige/vorssaint-utils` fork of `vorssaint/vorssaint-utils`.
- At 17:10 Asia/Shanghai every day, fetch and merge the upstream `main` branch into the local `main` branch, build the app with `./build.sh`, package it with `./Tools/make-dmg.sh`, and push `main` to `origin` (`imeilige/vorssaint-utils`).
- Before syncing, require a clean worktree and the expected `main` branch. Do not stash, discard, overwrite, or commit user changes. If the worktree is dirty or the branch is unexpected, stop and report it.
- If the merge conflicts, the build or packaging fails, or push fails, do not push a partial result; stop and report the exact failure.
- Do not install or replace the running app as part of this routine.
- After each run, report whether upstream had new commits, merge status, build/package result, pushed commit, and any blocker.

# Command-bar translation (2026-12-11)

- Approved design: built-in `fy <text>` with Youdao NMT, automatic languages, copy on Return, session cache and debounce.
- Credentials belong only in macOS Keychain; never in this file, source, defaults, logs, or Git.
- Implemented: signing/decoding, Keychain credentials, URLSession transport, 350 ms debounce, cancellation, session cache, top answer row, copy on Return and explicit error retry.
- Local credentials configured in Keychain. Production service verified with `hello → 你好`; a separate helper invocation confirmed stored credentials remain readable. No secret belongs in Git.
- Validation: `./build.sh --test-suite=command-bar` passed 1548 checks; `./build.sh`, `./Tools/make-dmg.sh`, deep/strict code-sign verification, DMG checksum verification and `git diff --check` passed. Existing generated-test `#sourceLocation` warnings remain.
- Output: `dist/Vorssaint-3.4.6.dmg`. Not installed; running app untouched. Interactive app/Keychain permission acceptance remains for the user. On 2026-12-12 the user authorized committing this feature and resuming upstream sync; HANDOFF.md remains tracked. dist/ and *.dmg remain ignored. Command-bar tests (1548 checks), build, DMG packaging, signature and checksum verification passed again before commit.
