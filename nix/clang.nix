# clang as Blood wants it. For C code in packages, Blood only accepts headers from a few system
# folders, or from `include` and `lib/clang` next to the compiler. On NixOS there are none in the
# first, so this puts real copies in the second.
{ clang, lib }:

let
  major = lib.versions.major clang.version;
in
clang.overrideAttrs (old: {
  postFixup = (old.postFixup or "") + ''
    cp -rL ${lib.getDev clang.libc}/include $out/include
    mkdir -p $out/lib/clang
    cp -rL $out/resource-root $out/lib/clang/${major}
    substituteInPlace $out/nix-support/cc-cflags \
      --replace-fail "-resource-dir=$out/resource-root" "-resource-dir=$out/lib/clang/${major}"
    substituteInPlace $out/nix-support/libc-cflags \
      --replace-fail "-idirafter ${lib.getDev clang.libc}/include" "-idirafter $out/include"
  '';
})
