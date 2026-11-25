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
    "git+https://github.com/storytold/craft-libs?rev=010702ee9b030844c852939095b1da0d0656a890#010702ee9b030844c852939095b1da0d0656a890" = "sha256-sL2rYOzMTIKOnaZgi5pyGhHsh0TA76pUFD6phS81MDI=";
    "git+https://github.com/storytold/craft-libs?rev=01315d9c92b5b0e69082d35ca56099461a1efd45#01315d9c92b5b0e69082d35ca56099461a1efd45" = "sha256-kGDEUIrIVX80dX/f9jczFUenheXqFGIhBivc9tKJb+I=";
    "git+https://github.com/storytold/craft-libs?rev=068e079c7be4b100a8a6b305b31ac881e069727e#068e079c7be4b100a8a6b305b31ac881e069727e" = "sha256-UbYMhYKXMr3DhsGhNQUf0IqudJH+8xyQtCYIJjHVLJQ=";
    "git+https://github.com/storytold/craft-libs?rev=081078bb1b44aeedfa5bef3d4f13d978dc77510a#081078bb1b44aeedfa5bef3d4f13d978dc77510a" = "sha256-3WBe1agO+EDxC4Y+Jkp4y31rjqTQZCSL5FbUrVD2bqI=";
    "git+https://github.com/storytold/craft-libs?rev=0d6dd8bed815b8366869a800d2bf22588ca62dcb#0d6dd8bed815b8366869a800d2bf22588ca62dcb" = "sha256-TPSHx8WYP53oAkcDLQLOhlbThs+kMrVg1rKLjY1BbKE=";
    "git+https://github.com/storytold/craft-libs?rev=1546550b0d4b79b8156a1fefaac8b3b317a4aee0#1546550b0d4b79b8156a1fefaac8b3b317a4aee0" = "sha256-w569g9WxNuKuQj/Qhcpdq8cW5qlc2tlkvo5BK1f5nGE=";
    "git+https://github.com/storytold/craft-libs?rev=23acc704933a9a5619a5cd1cddc9bb1fb5a9b2d3#23acc704933a9a5619a5cd1cddc9bb1fb5a9b2d3" = "sha256-m26EPPc9mK03WcqD7+tP3py+u59gXIJ0B49JlHMY1Qc=";
    "git+https://github.com/storytold/craft-libs?rev=30596f73c5ef851ba3dad9cf145669f391e2eb0d#30596f73c5ef851ba3dad9cf145669f391e2eb0d" = "sha256-XHvPKqyixID8CqeHCLNm8SOtCRecQFjGAH+11UlMkuM=";
    "git+https://github.com/storytold/craft-libs?rev=33be35625e252cc4f06aa375b3b428521faea37d#33be35625e252cc4f06aa375b3b428521faea37d" = "sha256-tyLwrwp5M+9ynTAHKjsdeHPoBFXll3bFvBuPi3EI+GE=";
    "git+https://github.com/storytold/craft-libs?rev=3b3104981bb3093904a12e44d6a3b41c6c4c39c8#3b3104981bb3093904a12e44d6a3b41c6c4c39c8" = "sha256-5NqPcwqAM9U+wd4kRFJxqcdP1jADW16a5vPtXey2C0A=";
    "git+https://github.com/storytold/craft-libs?rev=3b8e426a260695af840a2cd79a064d40778f939e#3b8e426a260695af840a2cd79a064d40778f939e" = "sha256-eEQQDCALVFT0E5stkYW+Q2HAZ9gkkZ5Ib5D/916WAUA=";
    "git+https://github.com/storytold/craft-libs?rev=3dff4793f1a5bd1f99a4fe3280d48f515158dff3#3dff4793f1a5bd1f99a4fe3280d48f515158dff3" = "sha256-5dwle+2eSYAo3CQfJuRuIM27d9PBDE21cQlo273spHY=";
    "git+https://github.com/storytold/craft-libs?rev=481f66d287b2a06845f3667a19daf35f0fe958ed#481f66d287b2a06845f3667a19daf35f0fe958ed" = "sha256-MEQfPyyr4XnMVHSjA/wE+1asPP80XcLtwe7xCCw+uBM=";
    "git+https://github.com/storytold/craft-libs?rev=53198114310dbc2b41e18e4eaf2fd83e69964189#53198114310dbc2b41e18e4eaf2fd83e69964189" = "sha256-3Lv1VdeSALw9c+d6zXpHxHkzn3KU4W44TP4esGhQ9Cg=";
    "git+https://github.com/storytold/craft-libs?rev=58964adec11197594d9b6b79a94ae6232221211a#58964adec11197594d9b6b79a94ae6232221211a" = "sha256-E/7zf4yyxQ9pGK4dDD+752/ejvZQHfifFxA0YO75XHk=";
    "git+https://github.com/storytold/craft-libs?rev=5a7a63a21dd03dd1a2bc6c308a3a6ce818caae87#5a7a63a21dd03dd1a2bc6c308a3a6ce818caae87" = "sha256-Kf7u2YULLGpxoG2VNAhc+E5KUyi/Qxe9Rx92FfytIOU=";
    "git+https://github.com/storytold/craft-libs?rev=6ac2a6a34ae83fc0f0bfb25a569ba6388b72266a#6ac2a6a34ae83fc0f0bfb25a569ba6388b72266a" = "sha256-sVWVenZ2XWwE9JblTqZgii4Tv5cDnJYRxip1quXFHwE=";
    "git+https://github.com/storytold/craft-libs?rev=6e03f65bf45181db77ba6229716e6624db9eb25b#6e03f65bf45181db77ba6229716e6624db9eb25b" = "sha256-BD+uNOEutI9lGz1sWcdOBC4+VgT/7HlwpWGY73ZiGxs=";
    "git+https://github.com/storytold/craft-libs?rev=75895c0321d8cb6e175a42466cba050352b117c5#75895c0321d8cb6e175a42466cba050352b117c5" = "sha256-hB4zl7MIIbSzuwXzsFiO6vvUgtufr9VHqLdgkvMH+BY=";
    "git+https://github.com/storytold/craft-libs?rev=762a06a4c6b48b522b7d4de84a87917ef90265e6#762a06a4c6b48b522b7d4de84a87917ef90265e6" = "sha256-cyjktjU+fsQFQaG/aKxq7xtj/mrpdLEqCjKgujCXaAE=";
    "git+https://github.com/storytold/craft-libs?rev=8503f24cb845268f47f97e829491114fe9ad1bfa#8503f24cb845268f47f97e829491114fe9ad1bfa" = "sha256-475oi4kqURnlBr1Z8LpBH2cA2VOYrrv1E0FEd06QIYg=";
    "git+https://github.com/storytold/craft-libs?rev=92d392cff132eaf53e13afff77f38b5c11b73aa0#92d392cff132eaf53e13afff77f38b5c11b73aa0" = "sha256-/8I9DcqtsznoYPo4ECc/rPQIal6P9gyPksrvVHDW6Mg=";
    "git+https://github.com/storytold/craft-libs?rev=9be9a63782298ab59cd9b7a42ee9cba4f42a5ccb#9be9a63782298ab59cd9b7a42ee9cba4f42a5ccb" = "sha256-P8GYGz4hEN7I0yzGQKIbi0g0Fh5LDqPTa0pFv03B+qc=";
    "git+https://github.com/storytold/craft-libs?rev=9eb02be84f21898e247daeb2af5827c9fe85a3a0#9eb02be84f21898e247daeb2af5827c9fe85a3a0" = "sha256-B8CqmpzANMDKdFjoS9nRljrG/39TmZFJH1xSwOay0Ko=";
    "git+https://github.com/storytold/craft-libs?rev=a3e0b5a9440d18f19422a9dca13516747b7d3181#a3e0b5a9440d18f19422a9dca13516747b7d3181" = "sha256-BM5OWOzixia+0Wyh4gojyXpcRelfPNiUmJ9niVMYN2U=";
    "git+https://github.com/storytold/craft-libs?rev=a7c6c9d61c6b36f4aec55b044f257340083fd571#a7c6c9d61c6b36f4aec55b044f257340083fd571" = "sha256-g7nxugkgFppQrUusogfwYiZ2zB4FZRVpgRYYj2jxANQ=";
    "git+https://github.com/storytold/craft-libs?rev=b72cb4d68ca09cf067f144afc1f13abe1e82e1ed#b72cb4d68ca09cf067f144afc1f13abe1e82e1ed" = "sha256-DaZ2+q+VFG7N2HSDG37u0fudblG8gnIBFFvVZFObBJY=";
    "git+https://github.com/storytold/craft-libs?rev=b8eaa8e2f3561f9fa27fcf3b7f67ce915e93caa3#b8eaa8e2f3561f9fa27fcf3b7f67ce915e93caa3" = "sha256-wIlqzK/dwBJ4hEEOAig1PkvJH2SGce2IzKyvbsT1K38=";
    "git+https://github.com/storytold/craft-libs?rev=b8f7d93b00dfb8f172938f3d2d796ae62dcfe123#b8f7d93b00dfb8f172938f3d2d796ae62dcfe123" = "sha256-x3pHb9RI7FwssE7kivrhRo/0lIbrJee7Ll5Wrn96AMw=";
    "git+https://github.com/storytold/craft-libs?rev=ba25ccd233934d1b2f74e3c0f235168bf5f13ef3#ba25ccd233934d1b2f74e3c0f235168bf5f13ef3" = "sha256-j6e4j5qWNwkeIS1SzF3wRXwip/9REXI/SyyYDHWAiKc=";
    "git+https://github.com/storytold/craft-libs?rev=bb8320f5fa5d20fa78a026d0de06fe4e2f08a099#bb8320f5fa5d20fa78a026d0de06fe4e2f08a099" = "sha256-o5JnyNjbkb5S4VXW2c9nDCAEN61PBRa1Ywo5snQBJ4U=";
    "git+https://github.com/storytold/craft-libs?rev=bc186ca719958fcce3b6ee24794277eabed14609#bc186ca719958fcce3b6ee24794277eabed14609" = "sha256-vjFuv9lELdNXE4FFW5JkfYEMl/WFZ+ffI0HhLNSgyTY=";
    "git+https://github.com/storytold/craft-libs?rev=bc4aae37bb219049596327fca971046dab0b78be#bc4aae37bb219049596327fca971046dab0b78be" = "sha256-mP5YuqZfOtTcp1uzOLOs7TqGnVzdfVq7Wz24ZNQA9NM=";
    "git+https://github.com/storytold/craft-libs?rev=c5a1cbfb5f9049f9270955caffb5bee5997aebf7#c5a1cbfb5f9049f9270955caffb5bee5997aebf7" = "sha256-BRkWxb796qLWtF1U1EqCZFa8h1YCuoAZcXrVWMN8MEY=";
    "git+https://github.com/storytold/craft-libs?rev=e11f9d9aebea5f6b8e74643c1ea1ed172ba5f545#e11f9d9aebea5f6b8e74643c1ea1ed172ba5f545" = "sha256-yTMWFdJDxJnbwHbing7TsrbmKRMhrjceMz5RwFJYt5g=";
    "git+https://github.com/storytold/craft-libs?rev=e2dc681a3#e2dc681a3ad8a47038da2f11ddd2c5e1c0454991" = "sha256-C5MEazbepHjZ0dIRgAeWEHDwrt2panclZMrrbEo6a/A=";
    "git+https://github.com/storytold/craft-libs?rev=e7873217287876f76a045550369c90a541693c33#e7873217287876f76a045550369c90a541693c33" = "sha256-Dww1Ui5DAxlxo21siF3WUZXSUx7ZyDjlBkycgljPqsQ=";
    "git+https://github.com/storytold/craft-libs?rev=f3b62ec61f45534392376492fc5ad33047375205#f3b62ec61f45534392376492fc5ad33047375205" = "sha256-Z6JTbIROXDFkdmdPmuLlo15uy7ZjxGX+EemLoz2G4gk=";
    "git+https://github.com/storytold/craft-libs?rev=fbb2d4b299d87191a79444c6e4e02d69d9325059#fbb2d4b299d87191a79444c6e4e02d69d9325059" = "sha256-h83Y1TW0m7oKqHCttkO5hpRpN/kKd5hNY0/2zSuZEiU=";
    "git+https://github.com/storytold/craft-libs?rev=fbb3f47f7ae712192586984af11ca8f6c0f64d33#fbb3f47f7ae712192586984af11ca8f6c0f64d33" = "sha256-XfSpUZWodGWlzWmqqy8Rcpa07R+5Tthxb+k8UrmkNRg=";
    "git+https://github.com/storytold/craft-libs?rev=fd5e2feff6ea25bed371a99cc732b3968d621505#fd5e2feff6ea25bed371a99cc732b3968d621505" = "sha256-HB6oIO8qOj1t36/9yuXNssdHMMiVeJdidnm/uSFaFps=";
    "git+https://github.com/storytold/egui.git?rev=6d518fc799681571963842f95b55a6b68431b15a#6d518fc799681571963842f95b55a6b68431b15a" = "sha256-xzgBk6K1X/MZ8WUlIdy+r/0cf1FDkhJJuwQHZX+WY9U=";
    "git+https://github.com/storytold/egui.git?rev=725a39fca940f77149ffbb9c58eef405a16997bc#725a39fca940f77149ffbb9c58eef405a16997bc" = "sha256-hpQBlzCfVuEd+UF264+POx//rmazIHF6IFQZ3TZ1yAk=";
    "git+https://github.com/storytold/filmcraft?rev=e7345f6e04a9bb921c2613a6aa92d162edf39b3b#e7345f6e04a9bb921c2613a6aa92d162edf39b3b" = "sha256-v6ZYa+C8z4iAT+rvs/xu4ZrI5TzEd6RNwo/9yBTtOwE=";
    "git+https://github.com/storytold/indd-utils?rev=7f3060e5bce78d21ea70e0d5eacb96edce15dfbe#7f3060e5bce78d21ea70e0d5eacb96edce15dfbe" = "sha256-9buHpnMVC8NPbe0JwF1guqoxeVv6PdO3OVcjSQk9fmk=";
    "git+https://github.com/storytold/vectorcraft.git?rev=6b3a6b8788ebcb420d69449199cbdf323888d27e#6b3a6b8788ebcb420d69449199cbdf323888d27e" = "sha256-bX2yTI2K4Xk4YNoNcS2WxyjJyp09iVtEJlqV37fVytM=";
    "git+https://github.com/storytold/winit.git?rev=a517b3846ee8457d84ee4975110bfda6797c44dc#a517b3846ee8457d84ee4975110bfda6797c44dc" = "sha256-+67bk7cqhM5VHqROL3PeghmhKJvlPIxhU73ay45vaxw=";
    "git+https://github.com/storytold/winprint.rs?rev=417ac3c4d14d3da5485a99c7d5ce8f05664ec312#417ac3c4d14d3da5485a99c7d5ce8f05664ec312" = "sha256-n1pcNaBGrnvSsE5MedeSRczJOMhfmF/LGFiiDTrG1GM=";
    "git+https://github.com/storytold/winprint.rs?rev=5f80b9baf6b58937c401656634e42d33f00ddf49#5f80b9baf6b58937c401656634e42d33f00ddf49" = "sha256-wnz/VbqQ3j/x1PEq6Elxu/oSjVqdONfqQmZ31NsTIIc=";
    "git+https://github.com/storytold/winprint.rs?rev=64e7afd4d1483512385012c340ecaaaf0f3beb7f#64e7afd4d1483512385012c340ecaaaf0f3beb7f" = "sha256-HGJ4iAWJxBVXc9bSitSSOma2nqn35KgWs2ATHUyjX1E=";
    "git+https://github.com/storytold/winprint.rs?rev=72951d7455ebcab569fbd9386c513d3d9f53fb02#72951d7455ebcab569fbd9386c513d3d9f53fb02" = "sha256-xiz6TGEu87zpleD7Y4e3hm7vRxEOyKBQaXa0EtiX9x8=";
    "git+https://github.com/storytold/winprint.rs?rev=8ae097ef941b432b0e7671b1ec3a506800e65e57#8ae097ef941b432b0e7671b1ec3a506800e65e57" = "sha256-32t8uIEiUHUzUYu4JowjFG8/CMvvFCdRgxd6mDBv0W4=";
    "git+https://github.com/storytold/winprint.rs?rev=bc06a7c48b768eb27a828c7986f6d2868b245ee0#bc06a7c48b768eb27a828c7986f6d2868b245ee0" = "sha256-RfhnAfv5CquYhaO9TOMg80U/ukgCySuJ0aP6SwaVT/4=";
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
    effectcraft = "sha256-CBcFe+ceuQhsU4SNd48096EBbNfqvT86UANGr8kXBhM=";
    pdfcraft = "sha256-4SDGmbSQcOplMfJ3w/2bUGeJ+fearqYepQh6izR2pOg=";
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
  cargoDeps = cargoVendor.overrideAttrs (old: {
    # Keep the real lock untouched for the setup hook's consistency check and --locked.
    buildCommand =
      old.buildCommand
      + ''
        ln -sf ${src}/Cargo.lock "$out/Cargo.lock"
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
