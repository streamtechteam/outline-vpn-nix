{ buildGoModule, fetchurl }:

buildGoModule {
  pname = "outline-client-backend";
  version = "1.23.0";

  src = fetchurl {
    url = "https://codeload.github.com/OutlineFoundation/outline-apps/tar.gz/40b2a2304fe19e2dfae262bd605e04ef31e07a9e";
    name = "outline-apps-40b2a230.tar.gz";
    hash = "sha256-aL6cHFm98wvnhHFTkeA34BHquuu2jRLwrynt9J8PQeE=";
  };

  proxyVendor = true;
  vendorHash = "sha256-cv2LSica0s5Vm83u0CSY/sAK06bjf/cgOpZDv6WoUuI=";

  postPatch = ''
    # The fallback directory is assigned to clientConfig, the local copy.
    substituteInPlace client/go/outline/client.go \
      --replace-fail 'if c.DataDir != "" {' 'if clientConfig.DataDir != "" {' \
      --replace-fail 'path.Join(c.DataDir, "services", keyID)' 'path.Join(clientConfig.DataDir, "services", keyID)'
  '';

  env.CGO_ENABLED = 1;
  env.GOTELEMETRY = "off";
  subPackages = [ "client/go/outline/electron" ];
  doCheck = false;

  buildPhase = ''
    runHook preBuild
    go build -trimpath -ldflags=-X=main.version=v1.16.11 -o tun2socks ./client/go/outline/electron
    go build -trimpath -buildmode=c-shared -ldflags=-X=main.version=v1.16.11 -o libbackend.so ./client/go/outline/electron
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 tun2socks "$out/bin/tun2socks"
    install -Dm755 libbackend.so "$out/lib/libbackend.so"
    runHook postInstall
  '';
}
