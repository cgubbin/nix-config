{ config, ... }:
let
  c = config.flake.nixosConfigurations.kitsune.config;
  h = c.home-manager.users.kit;
in
{
  # Discovery registers this definition but Kitsune never selects it.
  flake.modules.nixos.unselected-probe = {
    environment.variables.DENDRITIC_UNSELECTED_PROBE = "unexpected";
  };
  perSystem = { pkgs, lib, ... }: {
    checks.kitsune-config =
      assert !(c.environment.variables ? DENDRITIC_UNSELECTED_PROBE);
      assert c.system.stateVersion == "25.05";
      assert h.home.stateVersion == "26.05";
      assert !h.services.syncthing.enable;
      assert c.services.syncthing.user == "kit";
      assert c.services.syncthing.configDir == "/home/kit/.local/state/syncthing";
      assert builtins.elem "mnt-Media.mount" c.systemd.services.syncthing.bindsTo;
      assert c.security.pam.services ? hyprlock;
      assert c.services.ollama.enable;
      assert c.services.ollama.host == "127.0.0.1";
      assert !c.services.ollama.openFirewall;
      assert c.systemd.services.ollama.wantedBy == [ ];
      assert c.systemd.services.ollama.serviceConfig.MemoryMax == "160G";
      assert c.services.ollama.loadModels == [ ];
      assert !c.services.ollama.syncModels;
      assert c.services.prometheus.exporters.node.enable;
      assert !c.services.prometheus.exporters.node.openFirewall;
      assert builtins.elem "powersupplyclass" c.services.prometheus.exporters.node.enabledCollectors;
      assert c.services.prometheus.exporters.nvidia-gpu.enable;
      assert !c.services.prometheus.exporters.nvidia-gpu.openFirewall;
      assert c.systemd.services.prometheus-nvidia-gpu-exporter.wantedBy == [ ];
      assert c.systemd.services.kitsune-compute-awake.unitConfig.ConditionACPower;
      assert
        h.home-config.desktop.wayland.hypridleConfig.inhibitSuspendService
        == "kitsune-compute-awake.service";
      assert h.wayland.windowManager.hyprland.configType == "lua";
      assert lib.hasInfix "switch:on:Lid Switch" h.wayland.windowManager.hyprland.extraConfig;
      assert !(h.services.mako.enable or false);
      assert builtins.elem "graphical-session.target" h.systemd.user.services.swaync.Install.WantedBy;
      pkgs.runCommand "kitsune-config" { nativeBuildInputs = [ pkgs.git pkgs.hyprland ]; } ''
        export HOME="$TMPDIR" XDG_RUNTIME_DIR="$TMPDIR"
        Hyprland --verify-config --config ${h.xdg.configFile."hypr/hyprland.lua".source}
        test "$(git config --file ${
          h.xdg.configFile."git/config".source
        } --get user.email)" = chris.gubbin@gmail.com
        grep -q 'after_sleep_cmd = .*hyprctl dispatch.*hl.dsp.dpms' ${
          h.home.file.".config/hypr/hypridle.conf".source
        }
        if grep -q 'exec-once = .*swaync' ${h.xdg.configFile."hypr/hyprland.lua".source}; then exit 1; fi
        touch "$out"
      '';
  };
}
