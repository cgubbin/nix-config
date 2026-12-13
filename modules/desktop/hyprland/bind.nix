_: {
  flake.modules.homeManager."home-kit-features-desktop-hyprland-bind" =
    { lib, config, pkgs, ... }:
    let
      lua = lib.generators.toLua { };
      term = config.home.sessionVariables.TERMINAL;
      browser = config.home.sessionVariables.BROWSER;
      cmd = keys: command: flags: "hl.bind(${lua keys}, hl.dsp.exec_cmd(${lua command}), ${flags})";
      ordinary = [
        (cmd "SUPER + T" term "{}")
        (cmd "SUPER + B" browser "{}")
        (cmd "SUPER + C" "${lib.getExe pkgs.copyq} show" "{}")
        (cmd "SUPER + W" "${pkgs.swaynotificationcenter}/bin/swaync-client -t" "{}")
        (cmd "SUPER + P" "${term} ${lib.getExe pkgs.bluetui}" "{}")
        (cmd "SUPER + SHIFT + T" "${lib.getExe pkgs.darkman} toggle" "{}")
        (cmd "SUPER + X" "${pkgs.killall}/bin/killall -SIGUSR1 .waybar-wrapped" "{ release = true }")
        (cmd "SUPER + D" "${pkgs.coreutils}/bin/env QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=Fusion ${lib.getExe pkgs.master.albert} toggle" "{ release = true }")
        (cmd "SUPER + BackSpace" (lib.getExe pkgs.hyprlock) "{}")
        (cmd "XF86Launch5" (lib.getExe pkgs.hyprlock) "{}")
        (cmd "XF86Launch4" (lib.getExe pkgs.hyprlock) "{}")
        (cmd "XF86PowerOff" "${pkgs.systemd}/bin/systemctl suspend" "{}")
        (cmd "SUPER + XF86PowerOff" "${pkgs.systemd}/bin/poweroff" "{}")
      ];
      screenshots = map (x: cmd x.keys "${lib.getExe pkgs.grimblast} --notify ${x.args}" "{}") [
        { keys = "Print"; args = "copy area"; }
        { keys = "ALT + Print"; args = "save area"; }
        { keys = "SHIFT + Print"; args = "copy active"; }
        { keys = "CTRL + Print"; args = "copy screen"; }
        { keys = "SUPER + Print"; args = "copy window"; }
      ];
      media = map (x: cmd x.keys x.command x.flags) [
        { keys = "XF86AudioPlay"; command = "${lib.getExe pkgs.playerctl} play-pause"; flags = "{ locked = true }"; }
        { keys = "XF86AudioNext"; command = "${lib.getExe pkgs.playerctl} next"; flags = "{ locked = true }"; }
        { keys = "XF86AudioPrev"; command = "${lib.getExe pkgs.playerctl} previous"; flags = "{ locked = true }"; }
        { keys = "XF86MonBrightnessUp"; command = "${lib.getExe pkgs.brightnessctl} set +5%"; flags = "{ repeating = true }"; }
        { keys = "XF86MonBrightnessDown"; command = "${lib.getExe pkgs.brightnessctl} set 5%-"; flags = "{ repeating = true }"; }
        { keys = "XF86AudioRaiseVolume"; command = "${pkgs.pulseaudio}/bin/pactl set-sink-volume @DEFAULT_SINK@ +5%"; flags = "{ repeating = true }"; }
        { keys = "XF86AudioLowerVolume"; command = "${pkgs.pulseaudio}/bin/pactl set-sink-volume @DEFAULT_SINK@ -5%"; flags = "{ repeating = true }"; }
        { keys = "SHIFT + XF86AudioRaiseVolume"; command = "${pkgs.pulseaudio}/bin/pactl set-sink-volume @DEFAULT_SINK@ +1%"; flags = "{ repeating = true }"; }
        { keys = "SHIFT + XF86AudioLowerVolume"; command = "${pkgs.pulseaudio}/bin/pactl set-sink-volume @DEFAULT_SINK@ -1%"; flags = "{ repeating = true }"; }
        { keys = "XF86AudioMute"; command = "${pkgs.pulseaudio}/bin/pactl set-sink-mute @DEFAULT_SINK@ toggle"; flags = "{ repeating = true }"; }
        { keys = "SHIFT + XF86AudioMute"; command = "${pkgs.pulseaudio}/bin/pactl set-source-mute @DEFAULT_SOURCE@ toggle"; flags = "{ repeating = true }"; }
        { keys = "XF86AudioMicMute"; command = "${pkgs.pulseaudio}/bin/pactl set-source-mute @DEFAULT_SOURCE@ toggle"; flags = "{ repeating = true }"; }
      ];
    in {
      wayland.windowManager.hyprland.extraConfig = lib.mkIf (config.home-config.desktop.wayland.hyprland.enable && pkgs.stdenv.hostPlatform.isLinux) (lib.concatStringsSep "\n" (ordinary ++ screenshots ++ media));
    };
}
