{ config, ... }:
let
  top = config;
in
{
  flake.modules.homeManager."home-kit-features-desktop-hyprland" =
    { config, pkgs, lib, ... }:
    let
      cfg = config.home-config.desktop.wayland;
      lua = lib.generators.toLua { };
      monitorLua = m: ''
        hl.monitor(${lua ({ output = m.name; } // (if m.enabled then {
          mode = "${toString m.width}x${toString m.height}@${toString m.refreshRate}";
          position = "${toString m.x}x${toString m.y}";
          scale = m.scale;
        } else { disabled = true; }))})
      '';
    in
    {
      imports = [
        top.flake.modules.homeManager."home-kit-features-desktop-hyprland-bind"
        top.flake.modules.homeManager."home-kit-features-desktop-hyprland-decoration"
        top.flake.modules.homeManager."home-kit-features-desktop-hyprland-window-bind"
      ];
      wayland.windowManager.hyprland = lib.mkIf (cfg.hyprland.enable && pkgs.stdenv.hostPlatform.isLinux) {
        enable = true;
        xwayland.enable = true;
        configType = "lua";
        settings.config = {
          general = { gaps_in = 5; gaps_out = 10; border_size = 2; layout = "dwindle"; };
          decoration = {
            active_opacity = 0.8; inactive_opacity = 0.7; fullscreen_opacity = 0.8;
            rounding = 5;
            shadow = { enabled = true; range = 12; offset = "0 0"; };
          };
          animations.enabled = true;
          dwindle = { preserve_split = true; smart_split = true; };
          input = {
            kb_layout = "us"; kb_options = "ctrl:nocaps";
            numlock_by_default = true; resolve_binds_by_sym = true;
            touchpad = { disable_while_typing = true; natural_scroll = false; };
          };
          cursor = lib.mkIf cfg.hyprland.nvidia { no_hardware_cursors = true; };
          misc = { disable_splash_rendering = true; disable_hyprland_logo = true; mouse_move_enables_dpms = true; focus_on_activate = true; };
        };
        extraConfig = ''
          ${lib.concatMapStrings monitorLua config.monitors}
          hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
          hl.device({ name = "at-translated-set-2-keyboard", kb_layout = "us", kb_variant = "colemak_dh_ortho" })
          hl.on("hyprland.start", function()
            hl.exec_cmd(${lua (lib.getExe pkgs.copyq)})
            hl.exec_cmd(${lua "${pkgs.coreutils}/bin/env QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=Fusion ${lib.getExe pkgs.master.albert}"})
            hl.exec_cmd(${lua (lib.getExe pkgs.proton-vpn)})
            hl.exec_cmd(${lua "${lib.getExe pkgs._1password-gui} --ozone-platform=wayland"})
          end)
          ${lib.concatMapStringsSep "\n" (s: "hl.env(${lua (builtins.head (lib.splitString "," s))}, ${lua (lib.concatStringsSep "," (builtins.tail (lib.splitString "," s)))})") [
            "ELECTRON_OZONE_PLATFORM_HINT,auto" "NIXOS_OZONE_WL,1" "SDL_VIDEODRIVER,wayland"
            "_JAVA_AWT_WM_NONREPARENTING,1" "CLUTTER_BACKEND,wayland" "WLR_RENDERER,vulkan"
            "XDG_CURRENT_DESKTOP,Hyprland" "XDG_SESSION_DESKTOP,Hyprland" "GDK_SCALE,1.5"
            "HYPRCURSOR_THEME,Catppuccin-Macchiato-Teal" "HYPRCURSOR_SIZE,24"
            "XCURSOR_THEME,catppuccin-macchiato-teal-cursors" "XCURSOR_SIZE,24"
          ]}
        '';
      };
    };
}
