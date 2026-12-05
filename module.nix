{ config, lib, pkgs, ... }:

let
  cfg = config.programs.outline-client;
  runtimeDir = "/run/wrappers/outline-client";
  package = pkgs.callPackage ./package.nix { runtimeExecutable = "${runtimeDir}/Outline"; };
  appDir = "${package}/lib/outline-client";
in {
  options.programs.outline-client.enable = lib.mkEnableOption ''
    Outline VPN, including the upstream network capabilities on its executable
  '';

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = config.security.enableWrappers;
      message = "Outline Client requires the NixOS security wrapper mount.";
    }];
    environment.systemPackages = [ package ];
    boot.kernelModules = [ "tun" ];

    systemd.services.outline-client-setup = {
      description = "Prepare the Outline VPN executable and Chromium sandbox";
      wantedBy = [ "multi-user.target" ];
      before = [ "display-manager.service" ];
      unitConfig.RequiresMountsFor = [ "/run/wrappers" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        RestrictSUIDSGID = false;
      };
      script = ''
        install -d -m 0755 ${runtimeDir}
        for resource in ${appDir}/*; do
          case "$(basename "$resource")" in
            Outline|chrome-sandbox) ;;
            *) ln -sfn "$resource" ${runtimeDir}/ ;;
          esac
        done

        install -m 0755 ${appDir}/Outline ${runtimeDir}/Outline.new
        ${pkgs.libcap}/bin/setcap cap_net_admin,cap_dac_override+eip ${runtimeDir}/Outline.new
        install -m 4755 ${appDir}/chrome-sandbox ${runtimeDir}/chrome-sandbox
        mv -f ${runtimeDir}/Outline.new ${runtimeDir}/Outline
      '';
      postStop = ''
        rm -rf ${runtimeDir}
      '';
    };
  };
}
