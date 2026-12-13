_: {
  flake.modules.homeManager."home-kit-features-desktop-wayland-wm-hypridle" =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib) mkIf;
      cfg = config.home-config.desktop;
      enabled = pkgs.stdenv.hostPlatform.isLinux && cfg.wayland.enable;
    in
    {

      config = mkIf enabled {
        home.packages = with pkgs; [
          hypridle
        ];

        home.file.".config/hypr/hypridle.conf".text =
          let
            hyprlock = "${pkgs.hyprlock}/bin/hyprlock";
            loginctl = "${pkgs.systemd}/bin/loginctl";
            hyprctl = "${pkgs.hyprland}/bin/hyprctl";
            systemctl = "${pkgs.systemd}/bin/systemctl";
            suspendCommand =
              if cfg.wayland.hypridleConfig.inhibitSuspendService == null then
                "${systemctl} suspend"
              else
                toString (
                  pkgs.writeShellScript "hypridle-suspend-unless-computing" ''
                    if ! ${systemctl} is-active --quiet ${lib.escapeShellArg cfg.wayland.hypridleConfig.inhibitSuspendService}; then
                      exec ${systemctl} suspend
                    fi
                  ''
                );
          in
          ''
            $lock_cmd = ${hyprlock}
            $before_sleep_cmd = ${loginctl} lock-session
            $after_sleep_cmd = ${hyprctl} dispatch 'hl.dsp.dpms({ action = "enable" })'

            general {
                lock_cmd = $lock_cmd
                before_sleep_cmd = $before_sleep_cmd
                after_sleep_cmd = $after_sleep_cmd
            }

            listener {
                timeout = ${builtins.toString cfg.wayland.hypridleConfig.lockTime}
                on-timeout = ${hyprlock}
            }

            listener {
                timeout = ${builtins.toString cfg.wayland.hypridleConfig.displayOffTime}
                on-timeout = ${hyprctl} dispatch 'hl.dsp.dpms({ action = "disable" })'
                on-resume = ${hyprctl} dispatch 'hl.dsp.dpms({ action = "enable" })'
            }

            listener {
                timeout = ${builtins.toString cfg.wayland.hypridleConfig.suspendTime}
                on-timeout = ${suspendCommand}
            }
          '';
      };
    };
}
