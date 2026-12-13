_: {
  flake.modules.homeManager."home-kit-features-gui-linux" = {
    config,
    pkgs,
    lib,
    ...
  }: let
    inherit (lib) mkIf;
    cfg = config.home-config.gui;
  in {
    home.packages = mkIf (cfg.utils.enable && pkgs.stdenv.hostPlatform.isLinux) (
      with pkgs; [
        _1password-gui
        # drawio
        keymapp
        proton-vpn
        vlc
        zed-editor
        # Zotero is deferred: both pinned package sets require an EOL Firefox ESR.
      ]
    );
    # The package includes its tray icon among Python assets but does not
    # install that icon in an icon theme where Waybar can find it.
    xdg.dataFile."icons/hicolor/scalable/apps/proton-vpn-sign.svg" = mkIf (cfg.utils.enable && pkgs.stdenv.hostPlatform.isLinux) {
      source = "${pkgs.proton-vpn}/${pkgs.python3.sitePackages}/proton/vpn/app/gtk/assets/icons/proton-vpn-sign.svg";
    };
    xdg.desktopEntries."com.onepassword.OnePassword" = mkIf (cfg.utils.enable && config.home-config.desktop.wayland.hyprland.enable) {
      name = "1Password";
      exec = "${lib.getExe pkgs._1password-gui} --ozone-platform=wayland %U";
      icon = "1password";
      comment = "Password manager and secure wallet";
      settings.StartupWMClass = "com.onepassword.OnePassword";
      categories = [ "Office" ];
      mimeType = [ "x-scheme-handler/onepassword" "x-scheme-handler/onepassword8" ];
    };
  };
}
