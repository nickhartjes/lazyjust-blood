# The Blood toolchain, from its release archive. Keep the version equal to the one in mise.toml.
{ autoPatchelfHook, fetchurl, lib, stdenv }:

let
  version = "0.0.25";
  archives = {
    x86_64-linux = { arch = "x86_64"; hash = "sha256-DF6Qh37aKhdFANvgLzezWwxedxp+YJGbPrQstRf9foQ="; };
    aarch64-linux = { arch = "arm64"; hash = "sha256-aKDdCfQ4buijnEEghX4BX8lK+hgwypg0G7eg+ylLIkk="; };
  };
  archive = archives.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation {
  pname = "blood";
  inherit version;

  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-${archive.arch}.tar.gz";
    inherit (archive) hash;
  };
  sourceRoot = ".";

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];
  dontStrip = true;

  # blood looks for std-store and share next to itself.
  installPhase = ''
    runHook preInstall
    root=$(dirname "$(find . -name std-store -type d | head -1)")
    mkdir -p $out/libexec $out/bin
    cp -r "$root" $out/libexec/blood
    ln -s $out/libexec/blood/blood $out/bin/blood
    runHook postInstall
  '';

  meta = {
    description = "The Blood programming language";
    homepage = "https://github.com/anomalyco/blood";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.attrNames archives;
    mainProgram = "blood";
  };
}
