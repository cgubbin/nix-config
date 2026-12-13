_: {
  flake.modules.homeManager."home-kit-features-desktop-hyprland-decoration" =
    { config, lib, pkgs, ... }:
    {
      wayland.windowManager.hyprland.extraConfig = lib.mkIf (config.home-config.desktop.wayland.hyprland.enable && pkgs.stdenv.hostPlatform.isLinux) ''
        hl.curve("easein", { type = "bezier", points = { {0.11, 0}, {0.5, 0} } })
        hl.curve("easeout", { type = "bezier", points = { {0.5, 1}, {0.89, 1} } })
        hl.curve("easeinback", { type = "bezier", points = { {0.36, 0}, {0.66, -0.56} } })
        hl.curve("easeoutback", { type = "bezier", points = { {0.34, 1.56}, {0.64, 1} } })
        hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "easeoutback", style = "slide" })
        hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "easeinback", style = "slide" })
        hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "easeoutback" })
        hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "easeoutback", style = "slide" })
        hl.animation({ leaf = "fadeIn", enabled = true, speed = 3, bezier = "easeout" })
        hl.animation({ leaf = "fadeOut", enabled = true, speed = 3, bezier = "easein" })
        hl.animation({ leaf = "fadeSwitch", enabled = true, speed = 3, bezier = "easeout" })
        hl.animation({ leaf = "fadeShadow", enabled = true, speed = 3, bezier = "easeout" })
        hl.animation({ leaf = "fadeDim", enabled = true, speed = 3, bezier = "easeout" })
        hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "easeout" })
      '';
    };
}
