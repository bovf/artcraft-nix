# Validation and limits

Run the fast verification checks before compiling full applications:

```bash
nix fmt -- --check flake.nix packages
nix flake check --no-build --all-systems --no-write-lock-file
nix build .#checks.x86_64-linux.source-contract --no-link
nix build .#checks.x86_64-linux.cargo-resolution --no-link
nix build .#checks.x86_64-linux.photocraft-check-environment --no-link
```

## What each check covers

| Check | Scope |
| --- | --- |
| `source-contract` | Verifies pinned owners and revisions, required lockfiles, licenses, font hashes and OFL notices, Cargo Git output-hash allowlists, FilmCraft MIME entries, ArtCraft SQLX metadata, and PDFCraft ONNX model hashes |
| `cargo-resolution` | Runs offline `cargo metadata --locked` across all 16 native Cargo workspaces against vendored dependencies without compiling apps |
| `photocraft-check-environment` | Linux-only check for PhotoCraft's cgroup v2 test wrapper, memory detector cases, and zero child capabilities |
| Package `checkPhase` and `installCheckPhase` | Runs upstream Rust tests and `tests/dialog-runtime.py` wrapper checks when building free packages via `nix flake check` |

Only PDFCraft needs a full Cargo vendor hash: its lock contains identical crate
names and versions at different Git revisions. LightCraft 0.24.0 uses per-source
Git hashes and the same HarfBuzz build path correction as WordCraft. Recheck
this split when bumping tags.

## What these checks do not cover

- `artcraft` is excluded from automatic free-package checks because of its unfree bundled assets; build `nix build .#artcraft` explicitly when updating it.
- `aarch64-linux` and `aarch64-darwin` are evaluated on `x86_64-linux`, not natively built or executed.
- Automated builds do not verify host GPU drivers, physical audio devices, live Wayland portals, external cloud accounts, or every GUI workflow.
- Downstream Pi MCP integration and sandboxed Craft CLI smoke tests live in `pi-nix` and `badwater-ai`, not in this flake.
