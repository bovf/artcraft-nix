{
  lib,
  stdenv,
  rustPlatform,
  pkg-config,
  makeWrapper,
  alsa-lib,
  libglvnd,
  vulkan-loader,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  libxext,
  xdg-utils,
  dbus,
  zenity,
  ffmpeg,
  python3,
  desktop-file-utils,
  fetchurl,
  fetchgit,
  runCommand,
  writeShellScriptBin,
  bash,
  bubblewrap,
  util-linux,
  pname,
  src,
  fonts,
}: let
  manifest = builtins.fromTOML (builtins.readFile "${src}/Cargo.toml");
  version = manifest.workspace.package.version;
  audio = builtins.elem pname ["soundcraft" "filmcraft" "effectcraft" "deckcraft"];
  multimedia = builtins.elem pname ["soundcraft" "filmcraft" "effectcraft" "deckcraft"];
  # rfd 0.17 dlopens libdbus for portals, then falls back to Zenity.
  runtimeLibraries = [dbus libglvnd vulkan-loader wayland libxkbcommon libx11 libxcursor libxi libxrandr libxext];
  commands = [pname "${pname}-cli"];
  cargoFlags = lib.concatMap (name: ["--package" name]) commands;
  appId = "ai.storyteller.${pname}";
  # Craft Anything declares no document MIME type; the other apps ship one.
  hasMime = pname != "craft-anything";
  # Test buses must use the store's session config, never the host's /etc.
  portalTestBus = writeShellScriptBin "dbus-daemon" ''
    if [ "''${1-}" = --session ]; then
      shift
      set -- --config-file=${dbus}/share/dbus-1/session.conf "$@"
    fi
    exec ${dbus}/bin/dbus-daemon "$@"
  '';
  # PhotoCraft refuses imports when Nix's hidden cgroup constraints cannot be read.
  photocraftTestCargo = writeShellScriptBin "cargo" ''
    set -euo pipefail
    cargo="''${PHOTOCRAFT_CHECK_CARGO:-${rustPlatform.rust.cargo}/bin/cargo}"
    if [ "''${1-}" != test ]; then
      exec "$cargo" "$@"
    fi
    fixture=$(mktemp -d "$TMPDIR/photocraft-check.XXXXXX")
    mkdir -m 700 "$fixture/home"
    printf 'root:x:0:0:Fixture:/root:/bin/sh\n' > "$fixture/passwd"
    printf 'root:x:0:\n' > "$fixture/group"
    printf '00000000000000000000000000000001\n' > "$fixture/machine-id"
    printf '127.0.0.1 localhost\n::1 localhost\n' > "$fixture/hosts"
    exec ${bubblewrap}/bin/bwrap --unshare-all --uid 0 --gid 0 \
      --cap-add CAP_SYS_ADMIN --cap-add CAP_SETPCAP --die-with-parent --new-session \
      --ro-bind /nix/store /nix/store --bind "$NIX_BUILD_TOP" "$NIX_BUILD_TOP" \
      --proc /proc --dev /dev --tmpfs /tmp --dir /sys/fs/cgroup \
      --ro-bind "$fixture/passwd" /etc/passwd --ro-bind "$fixture/group" /etc/group \
      --ro-bind "$fixture/machine-id" /etc/machine-id --ro-bind "$fixture/hosts" /etc/hosts \
      --dir /bin --ro-bind ${bash}/bin/bash /bin/sh \
      --setenv HOME "$fixture/home" --chdir "$PWD" \
      ${bash}/bin/bash -euc '
        ${util-linux}/bin/mount -t cgroup2 -o ro,nosuid,nodev,noexec cgroup2 /sys/fs/cgroup
        test -r /sys/fs/cgroup/cgroup.controllers
        exec ${util-linux}/bin/setpriv --bounding-set=-all --inh-caps=-all --ambient-caps=-all --no-new-privs "$@"
      ' -- "$cargo" "$@"
  '';
  gitSourceHashes = {
    "git+https://github.com/storytold/acadrust.git?rev=468b9d8e317755209020d5d3f2f1c8a76210c47f#468b9d8e317755209020d5d3f2f1c8a76210c47f" = "sha256-8/tOhPDMcwt9yGdV+wekF9KhbLSeHsVy3VufoCOmWLQ=";
    "git+https://github.com/storytold/cpal?rev=46a1628163deed5c3304e042897cf061df6e6ab1#46a1628163deed5c3304e042897cf061df6e6ab1" = "sha256-6wR9g/9c1Va9O4nbfGrouAGIxTox9Jgy9pfCdWiJCUw=";
    "git+https://github.com/storytold/craft-ai-integrations?rev=d94a3593adcff504eaaad9e5aee4c84fd2f07a72#d94a3593adcff504eaaad9e5aee4c84fd2f07a72" = "sha256-d/tJzTJVVDsVtBvpILMF3+eEDGTt9BEp71b2bB8cn7Q=";
    "git+https://github.com/storytold/craft-libs?rev=21804e1e7e523b7d17d6ad6b80d401eee3e14320#21804e1e7e523b7d17d6ad6b80d401eee3e14320" = "sha256-p9lQiE4zrINd6YNGS+s2YgYtxYsZgMcRZWbQW3tSwcM=";
    "git+https://github.com/storytold/craft-libs?rev=2bfc45c49378effb801c6433758fb5aaa5d7808e#2bfc45c49378effb801c6433758fb5aaa5d7808e" = "sha256-+cgeaQkosSNys4e8zf0rLLj+TMGcuBduEZ9Cxjrmv9g=";
    "git+https://github.com/storytold/craft-libs?rev=32764922248316a8888aa68721cda80c368d505b#32764922248316a8888aa68721cda80c368d505b" = "sha256-aLSKtgKXQavpK29z4u//Kvd0tdUFnjthVWq+O/mybe4=";
    "git+https://github.com/storytold/craft-libs?rev=33fb95c7189686cab2fc0a6dbc1882ce7237e2c2#33fb95c7189686cab2fc0a6dbc1882ce7237e2c2" = "sha256-MiF6t6hG4kzRzkdGcrqbQ+4RRuQ32RZyNkEHr7hoLo8=";
    "git+https://github.com/storytold/craft-libs?rev=4b2db88329881496f2c1311ec43f22f86d582008#4b2db88329881496f2c1311ec43f22f86d582008" = "sha256-MUU1oX1NtDABRgZn4oqma7SuV9vX14IfjZpMap/S+XU=";
    "git+https://github.com/storytold/craft-libs?rev=5645472602bd6021c93542c3706c83d58ee1795d#5645472602bd6021c93542c3706c83d58ee1795d" = "sha256-yi4EHaxb+ohAxNqq52KRszyuQyEUGL5RHGzcY2W/EXI=";
    "git+https://github.com/storytold/craft-libs?rev=5f82a8131760d1ba737aa519436e14e346518ec3#5f82a8131760d1ba737aa519436e14e346518ec3" = "sha256-USVF8xwy/QHTPJEED4lVxHpYtWtqLIV6luthINBavo4=";
    "git+https://github.com/storytold/craft-libs?rev=6086036ba1adcaca4dc460da2810a870b02a837a#6086036ba1adcaca4dc460da2810a870b02a837a" = "sha256-oqqfQkNYHnxtku5F4i+E/GVC3Xd0eR6nJ9XyBVgvbNU=";
    "git+https://github.com/storytold/craft-libs?rev=85856141f16244b6487273426b6b72973bc1225c#85856141f16244b6487273426b6b72973bc1225c" = "sha256-vgDLGz2cO1EsNnikL8W0H8sZizFiIoPjI1JrL4wuTC0=";
    "git+https://github.com/storytold/craft-libs?rev=8945bdb09b36245a1d442438ce8876377ef430d0#8945bdb09b36245a1d442438ce8876377ef430d0" = "sha256-aU+E13VyBfmwNhTmVPxe5eL3ZD6954xTN3E18i0tDlc=";
    "git+https://github.com/storytold/craft-libs?rev=8fa4db64a9bb943520259ea95331a303ba788f21#8fa4db64a9bb943520259ea95331a303ba788f21" = "sha256-hHlxkc3HXBC8MQjBDBQTMYyXVNZZfO5iwpPIxRv+z0w=";
    "git+https://github.com/storytold/craft-libs?rev=9888a585552d872ec94734daf064f96a0a25c41e#9888a585552d872ec94734daf064f96a0a25c41e" = "sha256-ILsUSL0b4cTyd9SONLX33ciUnU3AC6e2skiYTxBcPXg=";
    "git+https://github.com/storytold/craft-libs?rev=98f178f25fc331ed06c91f17f8c5dab3624b22d8#98f178f25fc331ed06c91f17f8c5dab3624b22d8" = "sha256-qS37bZDztfxz/l6HqTZTTJ96bNzoHaB3illtiNlitek=";
    "git+https://github.com/storytold/craft-libs?rev=a4db799563c9ccd7217e1731ec34c58f6ba57248#a4db799563c9ccd7217e1731ec34c58f6ba57248" = "sha256-APB2lrPHUyFadeadsJyQb3ketiqlYKRnvvxcYV84+mY=";
    "git+https://github.com/storytold/craft-libs?rev=a754ce614e68eaa6f767c8ede383085666f89264#a754ce614e68eaa6f767c8ede383085666f89264" = "sha256-MS0VYRVQr6z9aalILixw3PB8VkQDTGRMWNosC5W3UNE=";
    "git+https://github.com/storytold/craft-libs?rev=b2d2a1e948c43d95aa769d4f0a06fe6b869edc39#b2d2a1e948c43d95aa769d4f0a06fe6b869edc39" = "sha256-jkqN5HaVDDIzzG6vkZSkjHWpCDWwTlWCgf/YsMqE5xY=";
    "git+https://github.com/storytold/craft-libs?rev=b8c299587211efa43d6dc7891924670b997d75ed#b8c299587211efa43d6dc7891924670b997d75ed" = "sha256-ZHHQJNYkdaC1YBpJ8QiKs9C46W/iE4RNezCq4mJ0atI=";
    "git+https://github.com/storytold/craft-libs?rev=cbb530cb7ab92b65f4d9c684a4f9e82eeb1cd0f4#cbb530cb7ab92b65f4d9c684a4f9e82eeb1cd0f4" = "sha256-8k/GbFrSZGu5HIA9JTU7fcjfzaBCzJxsMBoxBLw5RzE=";
    "git+https://github.com/storytold/egui.git?rev=079906a4e03f06680c1e971808416a25827c6685#079906a4e03f06680c1e971808416a25827c6685" = "sha256-0dYYNSLEloNmTBcZIZsAHS6TPCNeHy86Yxtt3uYjcSU=";
    "git+https://github.com/storytold/egui.git?rev=07c20531f89717e461c0f387dd1f9649553f9321#07c20531f89717e461c0f387dd1f9649553f9321" = "sha256-5huRioqRdELC/Na9fVCoKcCFFnSDd1z7e/ANQq73T2I=";
    "git+https://github.com/storytold/egui.git?rev=327a96f97134fe6b677b902a02534d4583043c4c#327a96f97134fe6b677b902a02534d4583043c4c" = "sha256-9OfPB5VTY41TTIkYoGqQ0GtGrhuylJ+xXn6ryy0Pp1o=";
    "git+https://github.com/storytold/egui.git?rev=b9770908e0f304896f9658d239a7b29cf8af1564#b9770908e0f304896f9658d239a7b29cf8af1564" = "sha256-Kmgvc5FI1Of6576Xvdyp29LySN9JIZFrDXrCuuLxQrY=";
    "git+https://github.com/storytold/egui.git?rev=c4550042e06a4bb43b2c453464b21e247e295dff#c4550042e06a4bb43b2c453464b21e247e295dff" = "sha256-TMNe9rITETBhV39ISlOs3CDymC0DDrREnNX/2Z7evb8=";
    "git+https://github.com/storytold/egui.git?rev=c81dc5608eb54a4c3ab3894ac1bc4401a1c1befe#c81dc5608eb54a4c3ab3894ac1bc4401a1c1befe" = "sha256-2H5BQM9Z0cZwBJveVeX9j+ylOWCw7eBHDNa64PsG2q8=";
    "git+https://github.com/storytold/egui.git?rev=dab3e05b3ee4636814834c5d846e12ebcf133dc6#dab3e05b3ee4636814834c5d846e12ebcf133dc6" = "sha256-y3k1iY3lNWhnTwvw5uj19VlbIPrah6KV5rqjDcIdMuM=";
    "git+https://github.com/storytold/egui.git?rev=f5025284445ea19c35f746d96fc0b75468b3f560#f5025284445ea19c35f746d96fc0b75468b3f560" = "sha256-0DbH55281NsLhu23fqLyFwWnRQZjv5/Rg7IOelza+7M=";
    "git+https://github.com/storytold/filmcraft?rev=0b5bcb0c69209a7e224a3752d76fe932ae82191e#0b5bcb0c69209a7e224a3752d76fe932ae82191e" = "sha256-YpRyqRmxntXrKKI4WMwmdtLGJl/QWL/rdCVLENoc3FI=";
    "git+https://github.com/storytold/harfbuzz.git?rev=f32ed1e548eaa8852bff47e49a90629a013a2faa#f32ed1e548eaa8852bff47e49a90629a013a2faa" = "sha256-PlEbAy24wV10hgRVj5hNVA+x9f6nR6ltWKOPC2LTDZw=";
    "git+https://github.com/storytold/indd-utils?rev=7f3060e5bce78d21ea70e0d5eacb96edce15dfbe#7f3060e5bce78d21ea70e0d5eacb96edce15dfbe" = "sha256-9buHpnMVC8NPbe0JwF1guqoxeVv6PdO3OVcjSQk9fmk=";
    "git+https://github.com/storytold/vectorcraft.git?rev=6b3a6b8788ebcb420d69449199cbdf323888d27e#6b3a6b8788ebcb420d69449199cbdf323888d27e" = "sha256-bX2yTI2K4Xk4YNoNcS2WxyjJyp09iVtEJlqV37fVytM=";
    "git+https://github.com/storytold/winit.git?rev=0dfcec0eb62fda5904137a63a6dd0c3d83295f45#0dfcec0eb62fda5904137a63a6dd0c3d83295f45" = "sha256-hOm6g830+D0o1s9GyRb8Hr9vt9iuOvHk3HCw9l+L1WQ=";
    "git+https://github.com/storytold/winit.git?rev=3fd7ae64762f82a73b78bd24f453f82c4291067d#3fd7ae64762f82a73b78bd24f453f82c4291067d" = "sha256-5HtewXYEtMUU95mJR5INbRBVqNNzU+bPsmhhjn3Iy6Q=";
    "git+https://github.com/storytold/winit.git?rev=60d49bec0ab21a0f085dd0f89587771d42fdeda4#60d49bec0ab21a0f085dd0f89587771d42fdeda4" = "sha256-pFyvXTo39vKL6uA5MDnfqq50QzGSycoU5hv3jmmjXh8=";
    "git+https://github.com/storytold/winit.git?rev=a517b3846ee8457d84ee4975110bfda6797c44dc#a517b3846ee8457d84ee4975110bfda6797c44dc" = "sha256-+67bk7cqhM5VHqROL3PeghmhKJvlPIxhU73ay45vaxw=";
    "git+https://github.com/storytold/winit.git?rev=e5ef8d206d4534296b198ea1299011910e785874#e5ef8d206d4534296b198ea1299011910e785874" = "sha256-k7xcicKDDT8+FLOdrnIGNr8Ak9x2P86NMCa/KkaJ250=";
    "git+https://github.com/storytold/winprint.rs?rev=08c5460c2874b07cb05ac77a593db10803ac6b05#08c5460c2874b07cb05ac77a593db10803ac6b05" = "sha256-0RNEC7DoNYpkzetfoNSeMOUNDG/Ljg4GnT6WI8Sn24w=";
    "git+https://github.com/storytold/winprint.rs?rev=5f80b9baf6b58937c401656634e42d33f00ddf49#5f80b9baf6b58937c401656634e42d33f00ddf49" = "sha256-wnz/VbqQ3j/x1PEq6Elxu/oSjVqdONfqQmZ31NsTIIc=";
    "git+https://github.com/storytold/winprint.rs?rev=64e7afd4d1483512385012c340ecaaaf0f3beb7f#64e7afd4d1483512385012c340ecaaaf0f3beb7f" = "sha256-HGJ4iAWJxBVXc9bSitSSOma2nqn35KgWs2ATHUyjX1E=";
    "git+https://github.com/storytold/winprint.rs?rev=8ae097ef941b432b0e7671b1ec3a506800e65e57#8ae097ef941b432b0e7671b1ec3a506800e65e57" = "sha256-32t8uIEiUHUzUYu4JowjFG8/CMvvFCdRgxd6mDBv0W4=";
    "git+https://github.com/storytold/winprint.rs?rev=96e4a323c54622a05e907c27cb90feb36fb380c7#96e4a323c54622a05e907c27cb90feb36fb380c7" = "sha256-PunyazBz4OGS2IhkWSeai/BdclSnr35WmADqetkSLRY=";
  };
  pdfModels = import ./pdf-models.nix {inherit lib fetchurl runCommand src;};
  lockContents = builtins.readFile "${src}/Cargo.lock";
  lock = builtins.fromTOML lockContents;
  unusedGitPatches = builtins.filter (p: lib.hasPrefix "git+" (p.source or "")) (lock.patch.unused or []);
  gitPackages = builtins.filter (p: lib.hasPrefix "git+" (p.source or "")) (lock.package ++ unusedGitPatches);
  # Cargo validates unused patch targets too; importCargoLock only reads package entries.
  vendorLockContents =
    lockContents
    + lib.concatMapStrings (p: ''

      [[package]]
      name = ${builtins.toJSON p.name}
      version = ${builtins.toJSON p.version}
      source = ${builtins.toJSON p.source}
    '')
    unusedGitPatches;
  gitPackageKey = p: "${p.name}-${p.version}";
  gitPackagesByKey = lib.groupBy gitPackageKey gitPackages;
  collisions = lib.any (group: lib.length (lib.unique (map (p: p.source) group)) > 1) (builtins.attrValues gitPackagesByKey);
  # These locks use identical crate names/versions at different Git revisions.
  # importCargoLock indexes by name-version; fetchCargoVendor separates sources.
  vendorHashes = {
    lightcraft = "sha256-hmoMAmjeHXP1/AinzZ7cNHJLpPxsYXdIJmbCBPsztfU=";
    pdfcraft = "sha256-Po3t4RNkXc7dg+RtZEoPo/8QoOWrLR7q0ltwqBOOQrs=";
  };
  cargoVendor = assert lib.assertMsg (lib.all (p: builtins.hasAttr p.source gitSourceHashes) gitPackages) "${pname}: add a verified hash for each new Cargo Git source";
  assert lib.assertMsg (collisions == builtins.hasAttr pname vendorHashes) "${pname}: review duplicate Git crate versions and vendor selection";
    if collisions
    then
      rustPlatform.fetchCargoVendor {
        inherit pname version src;
        hash = vendorHashes.${pname};
        preBuild = ''cp ${builtins.toFile "${pname}-vendor.Cargo.lock" vendorLockContents} Cargo.lock'';
      }
    else
      rustPlatform.importCargoLock {
        lockFileContents = vendorLockContents;
        outputHashes = lib.mapAttrs (_: packages: gitSourceHashes.${(builtins.head packages).source}) gitPackagesByKey;
      };
  # Cargo vendors the Rust subcrate separately; its build.rs otherwise assumes
  # the HarfBuzz repository's C++ source is still two directories above it.
  harfbuzzCrates = builtins.filter (p: p.name == "harfbuzz-subset-sys") lock.package;
  harfbuzzSrc =
    if harfbuzzCrates == []
    then null
    else
      assert builtins.length harfbuzzCrates == 1; let
        source = (builtins.head harfbuzzCrates).source;
        url = "https://github.com/storytold/harfbuzz.git";
      in
        assert lib.hasPrefix "git+${url}?" source;
          fetchgit {
            inherit url;
            rev = builtins.elemAt (lib.splitString "#" source) 1;
            hash = gitSourceHashes.${source};
          };
  cargoDeps = cargoVendor.overrideAttrs (old: {
    # Keep the real lock untouched for the setup hook's consistency check and --locked.
    buildCommand =
      old.buildCommand
      + ''
        ln -sf ${src}/Cargo.lock "$out/Cargo.lock"
      ''
      + lib.optionalString (harfbuzzSrc != null) ''
        crates=("$out"/harfbuzz-subset-sys-*)
        test "''${#crates[@]}" -eq 1
        crate="''${crates[0]}"
        test -L "$crate"
        cp -RL "$crate" "$TMPDIR/harfbuzz-subset-sys"
        chmod -R u+w "$TMPDIR/harfbuzz-subset-sys"
        substituteInPlace "$TMPDIR/harfbuzz-subset-sys/build.rs" \
          --replace-fail '"../../src/harfbuzz-subset.cc"' '"${harfbuzzSrc}/src/harfbuzz-subset.cc"' \
          --replace-fail 'cargo:rerun-if-changed=../../src' 'cargo:rerun-if-changed=${harfbuzzSrc}/src'
        rm -- "$crate"
        mv "$TMPDIR/harfbuzz-subset-sys" "$crate"
      '';
  });
in
  rustPlatform.buildRustPackage ({
      inherit pname src version cargoDeps;
      cargoBuildFlags = cargoFlags;
      cargoTestFlags = cargoFlags;
      nativeBuildInputs = [pkg-config makeWrapper];
      # Private portal buses and readable real memory constraints, only during tests.
      nativeCheckInputs = lib.optionals (stdenv.hostPlatform.isLinux && pname == "photocraft") [portalTestBus photocraftTestCargo];
      buildInputs = lib.optionals (stdenv.hostPlatform.isLinux && audio) [alsa-lib];
      env = {
        CRAFT_FONTS_DIR = toString fonts;
        CRAFT_FONTS_REQUIRED = "1";
        CARGO_PROFILE_RELEASE_LTO = "thin";
      };
      doCheck = true;
      postInstall =
        ''
              mkdir -p "$out/share/doc/${pname}"
              cp LICENSE-MIT LICENSE-APACHE "$out/share/doc/${pname}/"
              if [ -f NOTICE ]; then cp NOTICE "$out/share/doc/${pname}/"; fi
              for notice in ATTRIBUTION.md ATTRIBUTION.toml; do
                if [ -f "$notice" ]; then cp "$notice" "$out/share/doc/${pname}/"; fi
              done
              cp ${fonts}/ATTRIBUTION.md "$out/share/doc/${pname}/FONT-ATTRIBUTION.md"
              (cd ${fonts}/fonts; find . -name OFL.txt -type f -print0 | while IFS= read -r -d "" file; do
            install -Dm444 "$file" "$out/share/doc/${pname}/font-licenses/$file"
          done)
              if [ -f docs/brand/LICENSE-brand.txt ]; then
                cp docs/brand/LICENSE-brand.txt "$out/share/doc/${pname}/"
              fi
        ''
        + lib.optionalString stdenv.hostPlatform.isLinux ''
          mkdir -p "$out/share/applications" "$out/share/icons" "$out/share/mime/packages"
          cp packaging/linux/${appId}.desktop "$out/share/applications/"
          cp -r assets/app-icon/hicolor "$out/share/icons/"
          ${lib.optionalString hasMime ''cp packaging/linux/${appId}.mime.xml "$out/share/mime/packages/"''}
          for command in ${lib.escapeShellArgs commands}; do
            wrapProgram "$out/bin/$command" \
              --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibraries} \
              --prefix PATH : ${lib.makeBinPath ([xdg-utils zenity] ++ lib.optional multimedia ffmpeg)}
          done
        ''
        + lib.optionalString (stdenv.hostPlatform.isDarwin && multimedia) ''
          for command in ${lib.escapeShellArgs commands}; do
            wrapProgram "$out/bin/$command" --prefix PATH : ${lib.makeBinPath [ffmpeg]}
          done
        ''
        + lib.optionalString (pname == "pdfcraft") ''
          mkdir -p "$out/share/pdfcraft/models"
          cp -r ${pdfModels}/. "$out/share/pdfcraft/models/"
        '';
      doInstallCheck = true;
      nativeInstallCheckInputs = lib.optionals stdenv.hostPlatform.isLinux [desktop-file-utils python3];
      installCheckPhase =
        ''
          runHook preInstallCheck
          export HOME=$(mktemp -d)
          "$out/bin/${pname}" --version | grep -F '${version}'
          test -x "$out/bin/${pname}-cli"
          ${lib.optionalString stdenv.hostPlatform.isLinux ''
            desktop-file-validate "$out/share/applications/${appId}.desktop"
            test -f "$out/share/icons/hicolor/256x256/apps/${appId}.png"
            ${lib.optionalString hasMime ''test -f "$out/share/mime/packages/${appId}.mime.xml"''}
            python3 ${builtins.path {
              path = ../tests/dialog-runtime.py;
              name = "craft-dialog-runtime.py";
            }} ${lib.getLib dbus}/lib ${lib.getExe zenity} "$out" ${pname}
          ''}
          runHook postInstallCheck
        ''
        + lib.optionalString (pname == "pdfcraft") ''
          test -s "$out/share/pdfcraft/models/text-detection.onnx"
          test -s "$out/share/pdfcraft/models/text-recognition.onnx"
          test -s "$out/share/pdfcraft/models/ATTRIBUTION.toml"
        '';
      passthru =
        {
          upstreamVersion = version;
          tests =
            {
              cargo-resolution = import ../tests/cargo-resolution.nix {
                inherit runCommand rustPlatform src cargoDeps pname;
              };
            }
            // lib.optionalAttrs (stdenv.hostPlatform.isLinux && pname == "photocraft") {
              check-environment = import ../tests/photocraft-check-environment.nix {
                inherit runCommand src;
                inherit (rustPlatform.rust) rustc;
                testCargo = photocraftTestCargo;
                cc = stdenv.cc;
              };
            };
        }
        // lib.optionalAttrs (pname == "pdfcraft") {ocrModels = pdfModels;};
      meta = {
        description = "${lib.toUpper (lib.substring 0 1 pname)}${lib.substring 1 (-1) pname} desktop application and companion CLI";
        homepage = "https://github.com/storytold/${pname}";
        license = with lib.licenses; [mit asl20] ++ lib.optional (pname == "pdfcraft") cc-by-sa-40;
        platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
        mainProgram = pname;
      };
    }
    // lib.optionalAttrs (stdenv.hostPlatform.isLinux && pname == "photocraft") {
      preCheck = ''
        # Preserve the original auditable Cargo invocation, not a second test toolchain.
        export PHOTOCRAFT_CHECK_CARGO="$(command -v cargo)"
        test "$PHOTOCRAFT_CHECK_CARGO" != "${photocraftTestCargo}/bin/cargo"
        export PATH="${photocraftTestCargo}/bin:$PATH"
      '';
    })
