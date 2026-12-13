{ inputs, config, ... }:
let
  system = "x86_64-linux";
  master = _final: _prev: {
    master = import inputs.nixpkgs-master {
      inherit system;
      config.allowUnfree = true;
    };
  };
  unstable = _final: _prev: {
    unstable = import inputs.nixpkgs-unstable {
      inherit system;
      config.allowUnfree = true;
    };
  };
  firmware = _final: _prev: {
    sofFirmwareUnstable = (import inputs.nixpkgs-unstable { inherit system; }).sof-firmware;
  };
  protonTrayFix = _final: prev: {
    # Proton's D-Bus menu children must be variants; Waybar rejects the
    # malformed menu in 4.19.0. Remove once upstream ships the fix.
    # https://github.com/ProtonVPN/proton-vpn-gtk-app/issues/212
    proton-vpn = prev.proton-vpn.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace proton/vpn/app/gtk/widgets/main/tray_icon.py \
          --replace-fail 'dbus.Array([], signature="(ia{sv}av)")' 'dbus.Array([], signature="v")'
      '';
    });
  };
in
{
  flake.nixosConfigurations.kitsune = inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    modules = [
      config.flake.modules.nixos.kitsune-sync
      config.flake.modules.nixos.hosts-kitsune
      inputs.home-manager.nixosModules.home-manager
      inputs.stylix.nixosModules.stylix
      inputs.nix-index-database.nixosModules.nix-index
      {
        nixpkgs.overlays = [
          master
          unstable
          firmware
          protonTrayFix
        ];
        home-manager = {
          users.kit = config.flake.modules.homeManager.home-kit-kitsune;
          backupFileExtension = "backup_hm";
          sharedModules = [
            inputs.nixvim.homeModules.nixvim
            inputs.sops-nix.homeManagerModules.sops
            { nixpkgs.overlays = [ master protonTrayFix ]; }
          ];
        };
        programs.nix-index-database.comma.enable = true;
        programs.nix-index.enable = true;
        boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
      }
    ];
  };
}
