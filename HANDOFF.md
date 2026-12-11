# Daily upstream sync

- This repository is the `imeilige/vorssaint-utils` fork of `vorssaint/vorssaint-utils`.
- At 17:10 Asia/Shanghai every day, fetch and merge the upstream `main` branch into the local `main` branch, build the app with `./build.sh`, package it with `./Tools/make-dmg.sh`, and push `main` to `origin` (`imeilige/vorssaint-utils`).
- Before syncing, require a clean worktree and the expected `main` branch. Do not stash, discard, overwrite, or commit user changes. If the worktree is dirty or the branch is unexpected, stop and report it.
- If the merge conflicts, the build or packaging fails, or push fails, do not push a partial result; stop and report the exact failure.
- Do not install or replace the running app as part of this routine.
- After each run, report whether upstream had new commits, merge status, build/package result, pushed commit, and any blocker.
