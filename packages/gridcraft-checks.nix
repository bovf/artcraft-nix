{
  lib,
  stdenv,
  replaceVars,
  coreutils,
  bashNonInteractive,
  python3,
  libffi,
  mpdecimal,
}: old:
lib.optionalAttrs stdenv.hostPlatform.isLinux {
  patches =
    (old.patches or [])
    ++ [
      (replaceVars ./gridcraft-nix-sandbox-tests.patch {
        inherit coreutils python3;
        shell = lib.getExe bashNonInteractive;
        loader = stdenv.cc.bintools.dynamicLinker;
        runtime = lib.concatMapStringsSep ", " (p: ''"--read", "${p}/lib"'') (
          [stdenv.cc.libc stdenv.cc.cc.libgcc (lib.getLib libffi) (lib.getLib mpdecimal)]
          ++ map (p: p.lib or p.out or p) (
            builtins.filter (p: builtins.elem (lib.getName p) ["acl" "attr" "gmp" "gmp-with-cxx"]) coreutils.buildInputs
          )
        );
      })
    ];
  patchFlags = (old.patchFlags or ["-p1"]) ++ ["--fuzz=0"];
  # Missing Landlock must fail these checks, rather than making the tests skip.
  preCheck =
    (old.preCheck or "")
    + ''
      export CI=1
    '';
}
