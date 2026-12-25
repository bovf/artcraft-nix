{
  pkgs,
  inputs,
}: let
  pinnedRust = {
    # LLVM 21 in nixpkgs Rust 1.99 rejects RTen's AVX512 intrinsic.
    pdfcraft = pkgs.rust-bin.stable."1.98.1".minimal;
    # VectorCraft 0.27 requires 1.100; match the release's rust-toolchain.toml.
    vectorcraft = pkgs.rust-bin.stable."1.100.0".minimal;
  };
  # GridCraft 0.20 requires eight fields and excludes Noto CJK, including the new UI faces.
  gridcraftFonts = pkgs.runCommand "gridcraft-fonts" {} ''
    mkdir "$out"
    cp -R --no-preserve=mode ${inputs.craft-fonts}/{ATTRIBUTION.md,fonts} "$out/"
    sed -e '/ | fonts\/ui\//d' -e 's/ | ui$//' ${inputs.craft-fonts}/fonts/manifest.txt > "$out/fonts/manifest.txt"
  '';
  craft = name:
    pkgs.callPackage ./craft.nix ({
        pname = name;
        src = inputs.${name};
        fonts =
          if name == "gridcraft"
          then gridcraftFonts
          else inputs.craft-fonts;
      }
      // pkgs.lib.optionalAttrs (builtins.hasAttr name pinnedRust) {
        rustPlatform = pkgs.makeRustPlatform {
          cargo = pinnedRust.${name};
          rustc = pinnedRust.${name};
        };
      });
  # Match PDFCraft's Cargo C flag when nixpkgs links the system library instead.
  # The app must clear OPENSSL_ia32cap before it explicitly initializes crypto.
  pdfAwsLc =
    if pkgs.stdenv.hostPlatform.isLinux && pkgs.stdenv.hostPlatform.isx86_64
    then
      pkgs.aws-lc.overrideAttrs (old: {
        env =
          (old.env or {})
          // {NIX_CFLAGS_COMPILE = (old.env.NIX_CFLAGS_COMPILE or "") + " -DBORINGSSL_NO_STATIC_INITIALIZER";};
        # The TLS runner's handshaker must initialize explicitly, like bssl_shim.
        postPatch =
          (old.postPatch or "")
          + ''
            substituteInPlace ssl/test/handshaker.cc \
              --replace-fail '#include <openssl/bytestring.h>' $'#include <openssl/bytestring.h>\n#include <openssl/crypto.h>' \
              --replace-fail '  TestConfig initial_config, resume_config, retry_config;' \
                $'  CRYPTO_library_init();\n\n  TestConfig initial_config, resume_config, retry_config;'
          '';
      })
    else pkgs.aws-lc;
in {
  photocraft = craft "photocraft";
  lightcraft = craft "lightcraft";
  filmcraft = craft "filmcraft";
  pdfcraft = (craft "pdfcraft").overrideAttrs (old: {
    # The nixpkgs Cargo hook requires a packaged AWS-LC for PDF signing.
    buildInputs = (old.buildInputs or []) ++ [pdfAwsLc];
  });
  vectorcraft = (craft "vectorcraft").overrideAttrs (old: {
    patches = (old.patches or []) ++ [./vectorcraft-procfs-rss.patch];
  });
  effectcraft = craft "effectcraft";
  designcraft = craft "designcraft";
  wordcraft = craft "wordcraft";
  cadcraft = craft "cadcraft";
  gridcraft = (craft "gridcraft").overrideAttrs (pkgs.callPackage ./gridcraft-checks.nix {});
  deckcraft = craft "deckcraft";
  soundcraft = craft "soundcraft";
  figcraft = craft "figcraft";
  texturecraft = craft "texturecraft";
  materialcraft = craft "materialcraft";
  craft-anything = (craft "craft-anything").overrideAttrs (old: {
    # The locked TLS dependency now uses system AWS-LC through the Cargo hook.
    buildInputs = (old.buildInputs or []) ++ [pkgs.aws-lc];
  });
  artcraft = pkgs.callPackage ./artcraft.nix {src = inputs.artcraft;};
}
