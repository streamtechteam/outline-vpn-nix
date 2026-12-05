# Outline VPN for NixOS

An unofficial Nix flake for the official Outline Client 1.23.0 on x86-64 and ARM64 Linux. It fetches versioned Debian packages from [Outline’s APT repository](https://support.getoutline.org/client/getting-started/install-linux/) and extracts them with Nix.

## Install on NixOS

Add the input to your system flake:

```nix
inputs.outline-vpn.url = "github:streamtechteam/outline-vpn-nix";
```

Add the module and option to the `modules` list for your machine. The example assumes your flake’s `outputs` function receives `inputs`.

```nix
modules = [
  ./configuration.nix
  inputs.outline-vpn.nixosModules.default
  { programs.outline-client.enable = true; }
];
```

For this private repository, your Nix GitHub fetcher needs credentials with read access. You can also clone it with your existing Git credentials and point the flake input at the checkout.

Run your usual `nixos-rebuild switch`, open **Outline** from your application menu (or run `outline-client`), and add an Outline access key.

The module loads TUN and prepares the executable under `/run/wrappers/outline-client` with the same `CAP_NET_ADMIN` and `CAP_DAC_OVERRIDE` capabilities as the upstream Debian installer. It also installs the upstream Chromium setuid sandbox helper there. This keeps both privileged files in a root-owned runtime directory and leaves the Nix store immutable.

## Build from a checkout

```sh
nix build
```

The standalone package is available as `packages.<system>.outline-client`. Use the NixOS module to install the VPN permissions and sandbox helper for normal desktop use.

## Update Outline

Use the new version and the per-architecture `Filename` and SHA-256 from the official APT package index to update `package.nix`, then build on each architecture. Update the Nixpkgs pin independently with `nix flake update nixpkgs`.
