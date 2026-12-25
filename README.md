# artcraft-nix

Revision-pinned Nix source packages for the [Storytold](https://github.com/storytold) creative applications. You can import this flake from NixOS, Home Manager, or another flake without depending on `pl-badwater`.

This is independent packaging, not an official Storytold release.

## Packages

| Package | Companion CLI | Role |
| --- | --- | --- |
| `photocraft` (default) | `photocraft-cli` | Image editing |
| `lightcraft` | `lightcraft-cli` | Photo library and RAW development |
| `filmcraft` | `filmcraft-cli` | Video editing |
| `pdfcraft` | `pdfcraft-cli` | PDF tools and English OCR |
| `vectorcraft` | `vectorcraft-cli` | Vector illustration |
| `effectcraft` | `effectcraft-cli` | Motion graphics and effects |
| `designcraft` | `designcraft-cli` | Page layout and publishing |
| `wordcraft` | `wordcraft-cli` | Word processing |
| `cadcraft` | `cadcraft-cli` | CAD |
| `gridcraft` | `gridcraft-cli` | Spreadsheets |
| `deckcraft` | `deckcraft-cli` | Presentations |
| `soundcraft` | `soundcraft-cli` | Audio workstation |
| `figcraft` | `figcraft-cli` | Interface design and prototyping |
| `texturecraft` | `texturecraft-cli` | 3D texture painting |
| `materialcraft` | `materialcraft-cli` | Node-based material design |
| `craft-anything` | `craft-anything-cli` | Permission-first software exploration |
| `artcraft` | none | Tauri and React creative studio (non-free, opt-in) |

Every package builds from a pinned upstream release tag and Cargo lockfile in `flake.lock`. The 16 native Rust/egui packages install desktop entries, icons, shared `craft-fonts` (with OFL notices), and runtime wrappers. Linux wrappers add graphics loaders, `libdbus-1.so`, and Zenity for `rfd` file dialogs, while relying on the host GPU driver and desktop portal. See [docs/linux-file-dialogs.md](docs/linux-file-dialogs.md).

A few packages carry targeted Nix build adaptations without changing app behavior:
- `pdfcraft` pairs with Rust 1.98.1 to avoid an AVX-512 intrinsic mismatch in newer LLVM builds, bundles hash-verified ONNX OCR models (CC-BY-SA-4.0), and links pinned `aws-lc`.
- `craft-anything` links pinned `aws-lc`; `artcraft` links system `libgit2` and `sqlite`.
- `photocraft` runs Linux tests inside an unprivileged user/network/cgroup namespace with a read-only cgroup v2 view and dropped capabilities.
- `gridcraft` uses an eight-column view of the font manifest without the new Noto CJK UI faces, preserving its upstream parser and asset policy. Its Linux sandbox tests invoke Nix paths instead of FHS `/bin/cat`.
- `vectorcraft` uses upstream's Rust 1.100.0 toolchain and reads Linux RSS and peak RSS from `/proc/self/status` with a `ps` fallback.
- `lightcraft` and `wordcraft` patch `harfbuzz-subset-sys` build paths inside vendored Cargo dependencies.
- `pdfcraft` uses a full Cargo vendor hash to keep same-version Git crates at different revisions distinct.

Some upstream releases show self-update prompts inside the GUI. Update the pinned tags in `flake.nix` and rebuild instead of replacing Nix store binaries.

## Build and run

Source builds use substantial RAM and CPU. Bound parallel jobs on smaller machines:

```bash
nix build .#photocraft --no-link --max-jobs 1 --cores 3
nix run .#photocraft -- --version
nix shell .#photocraft --command photocraft-cli --help
```

Supported systems: `x86_64-linux`, `aarch64-linux`, `aarch64-darwin`. Intel macOS is not supported by current nixpkgs. On non-NixOS Linux you may need a graphics bridge such as `nixGL`; WSL GUI runs need WSLg. Darwin builds provide CLI launchers, not signed `.app` bundles.

## Import into another flake

Direct package selection uses this flake's pinned nixpkgs and Rust toolchain:

```nix
{
  inputs.artcraft-nix.url = "github:bovf/artcraft-nix/main";

  outputs = { nixpkgs, artcraft-nix, ... }: {
    # Inside a NixOS or Home Manager module:
    environment.systemPackages = [
      artcraft-nix.packages.x86_64-linux.photocraft
      artcraft-nix.packages.x86_64-linux.vectorcraft
    ];
  };
}
```

You can also apply `inputs.artcraft-nix.overlays.default` and install `pkgs.photocraft`, `pkgs.figcraft`, and so on. The overlay uses your nixpkgs toolchain except for PDFCraft (Rust 1.98.1) and VectorCraft (Rust 1.100.0). Following another nixpkgs revision requires a compatible Rust toolchain (Rust 1.95+ for most apps, 1.97+ for Craft Anything) and a fresh build check.

## ArtCraft licensing

ArtCraft 0.41.1 dual-licenses its code under MIT or Apache-2.0, but bundled third-party assets are excluded from that grant. Both `artcraft` and `artcraft-frontend` stay marked unfree and are excluded from default packages, automatic checks, consumer installs, and binary caches.

Running `nix build .#artcraft` builds it locally for personal use. Overlay consumers who choose to build it must explicitly allow `"artcraft"` and `"artcraft-frontend"` in `nixpkgs.config.allowUnfreePredicate`. Do not redistribute packaged ArtCraft binaries without verifying rights to the bundled assets.

The 16 native Craft packages declare MIT or Apache-2.0 for code. Embedded fonts carry OFL notices, PDF OCR data carries CC-BY-SA-4.0, and upstream brand assets keep their own terms.

## Updating and checks

```bash
nix fmt -- --check flake.nix packages
nix flake check --no-build --all-systems --no-write-lock-file
nix build .#checks.x86_64-linux.source-contract --no-link
nix build .#checks.x86_64-linux.cargo-resolution --no-link
nix flake check --no-write-lock-file --max-jobs 1 --cores 3
```

To update releases, edit the release-tag URLs in `flake.nix` first (`nix flake update` does not advance fixed tags), then lock and build:

```bash
nix flake update photocraft artcraft lightcraft filmcraft pdfcraft vectorcraft \
  effectcraft designcraft wordcraft cadcraft gridcraft deckcraft soundcraft \
  figcraft texturecraft materialcraft craft-anything
```

Update `craft-fonts`, `nixpkgs`, and `rust-overlay` separately when needed. Cargo Git dependencies require verified output hashes in `packages/craft.nix`, and ArtCraft frontend updates require refreshing `npmDepsHash` in `packages/artcraft.nix`. See [docs/validation.md](docs/validation.md), [.agents/AGENTS.md](.agents/AGENTS.md), and [.agents/workflows.md](.agents/workflows.md).

## Mirrors

Private GitLab (`git@gitlab.dobryops.com:nix/artcraft-nix.git`) is canonical. Protected `main` pushes mirror source only to `https://github.com/bovf/artcraft-nix` and `https://codeberg.org/bovfbovf/artcraft-nix` via `.gitlab-ci.yml`. CI does not build or upload packages.
