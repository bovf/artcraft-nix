# Maintenance workflows

## Update all applications

1. Check the latest non-draft, non-prerelease GitHub tag for each of the 17 `storytold/*` repositories. Do not use development snapshots unless requested.
2. Update the explicit tag URLs in `flake.nix`, then lock all 17 inputs together:

```bash
nix flake update photocraft artcraft lightcraft filmcraft pdfcraft vectorcraft \
  effectcraft designcraft wordcraft cadcraft gridcraft deckcraft soundcraft \
  figcraft texturecraft materialcraft craft-anything
```

Update `craft-fonts`, `nixpkgs`, and `rust-overlay` separately when needed.

3. Check dependency and asset changes before building. Compare `Cargo.lock` git entries against `packages/craft.nix`, compute exact `fetchgit` output hashes, and update the allowlist (Cargo still validates unused `[patch]` entries during offline resolution, so keep those in the lock and allowlist without activating them). If `frontend/package-lock.json` changed in ArtCraft, refresh `npmDepsHash` in `packages/artcraft.nix` via `prefetch-npm-deps` (using the recipe's `NPM_FETCHER_VERSION`) or by building `.#artcraft.frontend.npmDeps` once against `lib.fakeHash` and replacing it with the reported hash; never commit `lib.fakeHash`. Inspect `craft-fonts` manifests/OFL notices and PDFCraft `ATTRIBUTION.toml` ONNX model hashes, and check whether `packages/gridcraft-nix-sandbox-tests.patch`, `packages/vectorcraft-procfs-rss.patch`, and the WordCraft `harfbuzz-subset-sys` patch still apply cleanly or can be retired.

4. Validate contracts first, then build with bounded parallelism:

```bash
nix fmt -- --check flake.nix packages
nix flake check --no-build --all-systems --no-write-lock-file
nix build --no-link --no-write-lock-file .#checks.x86_64-linux.source-contract
nix build --no-link --no-write-lock-file .#checks.x86_64-linux.cargo-resolution
nix build --no-link --no-write-lock-file .#checks.x86_64-linux.photocraft-check-environment
nix flake check --no-write-lock-file --max-jobs 1 --cores 3
```

Build `.#artcraft` explicitly when updating ArtCraft (it is excluded from `nix flake check`). For a single-app update, run `nix flake update <name>` and build only the affected packages.

5. Before publishing, verify `git diff --check`, run offline Gitleaks and TruffleHog on staged changes and incoming commits, and get explicit approval before pushing to GitLab.

## Mirror CI

`.gitlab-ci.yml` mirrors protected `main` source commits to `bovf/artcraft-nix` (GitHub) and `bovfbovf/artcraft-nix` (Codeberg) on the `nix-cache` runner. Keep it aligned with `pi-nix/.gitlab-ci.yml`. Do not add package builds, binary cache pushes, or credentials to CI YAML. After an approved push to `main`, verify the GitLab pipeline status, both mirror heads, and the GitHub source NAR before advancing downstream consumer locks.
