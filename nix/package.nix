{ blood
, bloodClang
, cacert
, git
, just
, lib
, lld
, makeWrapper
, stdenv
}:

let
  version = lib.head (builtins.match ".*\n *version: \"([^\"]+)\".*" (builtins.readFile ../package.blood));

  # The packages in package.lock, as `blood pkg fetch` leaves them in its cache.
  # After changing package.lock, set the hash to lib.fakeHash and build to get the new one.
  deps = stdenv.mkDerivation {
    pname = "lazyjust-deps";
    inherit version;
    src = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [ ../package.blood ../package.lock ];
    };
    nativeBuildInputs = [ blood cacert git ];
    buildPhase = ''
      export HOME=$TMPDIR
      blood pkg fetch
    '';
    installPhase = ''
      cp -r $HOME/.cache/blood/v1/pkgs $out
      chmod -R u+w $out
      rm -rf $out/git $out/.tree.*
    '';
    dontFixup = true;
    outputHashMode = "recursive";
    outputHash = "sha256-i1Uq7U8YeTQTKJS5kE9RI+R/hXEVhyHVvksEbG4aw+4=";
  };
in
stdenv.mkDerivation {
  pname = "lazyjust";
  inherit version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../assets ../justfile ../package.blood ../package.lock ../src ../tests ];
  };

  nativeBuildInputs = [ blood just lld makeWrapper ];
  env.BLOOD_CC = "${bloodClang}/bin/clang";

  # The sandbox has no /usr/bin/env.
  postPatch = ''
    substituteInPlace justfile --replace-fail '#!/usr/bin/env bash' '#!${stdenv.shell}'
  '';
  configurePhase = ''
    runHook preConfigure
    export HOME=$TMPDIR
    mkdir -p $HOME/.cache/blood/v1
    cp -r ${deps} $HOME/.cache/blood/v1/pkgs
    chmod -R u+w $HOME/.cache/blood
    runHook postConfigure
  '';
  buildPhase = ''
    runHook preBuild
    just build
    runHook postBuild
  '';

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    just test
    runHook postCheck
  '';

  # A `just` of the user's own goes first.
  installPhase = ''
    runHook preInstall
    install -Dm755 dist/lazyjust $out/bin/lazyjust
    wrapProgram $out/bin/lazyjust --suffix PATH : ${lib.makeBinPath [ just ]}
    runHook postInstall
  '';

  passthru = { inherit deps; };

  meta = {
    description = "A terminal UI for the just command runner";
    homepage = "https://github.com/nickhartjes/lazyjust-blood";
    license = with lib.licenses; [ mit asl20 ];
    platforms = blood.meta.platforms;
    mainProgram = "lazyjust";
  };
}
