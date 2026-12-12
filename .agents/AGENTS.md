# Agent guide for artcraft-nix

Standalone Nix flake packaging the 17 Storytold applications (16 native Rust/egui apps plus Tauri `artcraft`) and shared `craft-fonts`.

## Repository map

- `flake.nix`: pinned release-tag inputs, toolchain pins (`nixpkgs`, `rust-overlay`), overlays, packages, and checks.
- `packages/craft.nix`: shared native Rust/egui builder, Cargo Git hash allowlist, Linux runtime wrappers, and `dialog-runtime.py` install check.
- `packages/default.nix`: per-app definitions for the 16 native packages, PDFCraft ONNX models, and targeted build patches.
- `packages/artcraft.nix`: separate unfree Tauri/React studio recipe (`artcraft` and `artcraft-frontend`).
- `tests/`: `source-contract.py`, `cargo-resolution.nix`, `dialog-runtime.py`, and `photocraft-check-environment.{nix,rs}`.

## Rules to preserve

1. Keep app versions derived from pinned upstream manifests instead of duplicating a version table.
2. Never add fake hashes, floating fetches, or unchecked Cargo Git fetches. Every Cargo Git dependency needs a verified output hash in `packages/craft.nix`; unknown entries must fail closed.
3. Keep `artcraft` and `artcraft-frontend` marked unfree and excluded from default packages, free checks, and binary caches.
4. Keep `SQLX_OFFLINE=true` and BoringSSL patches intact in `packages/artcraft.nix`.
5. Keep PhotoCraft's cgroup v2 test wrapper and GridCraft's sandbox confinement tests intact; never disable tests to make a build pass.
6. Update `README.md` and `docs/` whenever ownership, compiler pins, or build workarounds change.
7. Never commit secrets, decrypt host keys, push without approval, or activate consumer systems from this repo.

See [workflows.md](workflows.md) for the full release-update and mirror-CI procedures.
