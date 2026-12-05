{ lib, stdenv, stdenvNoCC, fetchurl, dpkg, autoPatchelfHook, runtimeShell, patchelf
, alsa-lib, at-spi2-core, cairo, cups, dbus, expat, fontconfig, glib, gtk3
, libdrm, libgbm, libnotify, libxcb, libxkbcommon, libx11, libxcomposite
, libxdamage, libxext, libxfixes, libxrandr, libxtst, nspr, nss, pango
, libappindicator-gtk3
, runtimeExecutable ? null
}:

let
  source = {
    x86_64-linux = {
      arch = "amd64";
      id = "037bb262f4331897e0abf2e72d06a327";
      hash = "sha256-LU0bskeT5qJ5WtF0RRODvYkjruE1f48ehZJo0MopKBs=";
    };
    aarch64-linux = {
      arch = "arm64";
      id = "6dd4988a240011dd6150e0a549302541";
      hash = "sha256-kkuVMFDVDBhGH2m/SvzspPcH1ggehIFlRTThoV80bbE=";
    };
  }.${stdenv.hostPlatform.system};
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "outline-client";
  version = "1.23.0";

  src = fetchurl {
    url = "https://us-apt.pkg.dev/projects/jigsaw-outline-apps/pool/outline-client/outline-client_${finalAttrs.version}_${source.arch}_${source.id}.deb";
    inherit (source) hash;
  };

  nativeBuildInputs = [ dpkg autoPatchelfHook patchelf ];
  buildInputs = [
    alsa-lib at-spi2-core cairo cups dbus expat fontconfig glib gtk3 libdrm
    libgbm libnotify libxcb libxkbcommon libx11 libxcomposite libxdamage
    libxext libxfixes libxrandr libxtst nspr nss pango libappindicator-gtk3
    stdenv.cc.cc.lib
  ];
  runtimeDependencies = [ libnotify libappindicator-gtk3 ];
  dontStrip = true;
  dontAutoPatchelf = true;

  unpackPhase = ''
    runHook preUnpack
    test "$(dpkg-deb -f "$src" Version)" = "${finalAttrs.version}"
    test "$(dpkg-deb -f "$src" Architecture)" = "${source.arch}"
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib" "$out/bin"
    cp -a opt/Outline "$out/lib/outline-client"
    cp -a usr/share "$out/share"
    substituteInPlace "$out/share/applications/Outline.desktop" \
      --replace-fail /opt/Outline/Outline "$out/bin/outline-client"
    # The privileged executable is installed by the NixOS service at runtime.
    target=${if runtimeExecutable == null then ''"$out/lib/outline-client/Outline"'' else lib.escapeShellArg runtimeExecutable}
    {
      printf '%s\n' '#!${runtimeShell}'
      printf 'exec %q "$@"\n' "$target"
    } > "$out/bin/outline-client"
    chmod +x "$out/bin/outline-client"
    runHook postInstall
  '';

  # The NixOS module runs a copy with file capabilities. In secure-execution
  # mode the loader may reject an origin-relative path in a privileged binary.
  postFixup = ''
    addAutoPatchelfSearchPath "$out/lib/outline-client"
    autoPatchelf "$out"
    patchelf --set-rpath "$out/lib/outline-client:$(patchelf --print-rpath "$out/lib/outline-client/Outline")" \
      "$out/lib/outline-client/Outline"
  '';

  meta = {
    description = "Outline VPN desktop client";
    homepage = "https://getoutline.org/";
    license = lib.licenses.asl20;
    mainProgram = "outline-client";
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
