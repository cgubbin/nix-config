_: {
  flake.modules.nixos."hosts-common-optional-stylix" =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    {
      stylix = {
        enable = true;
        polarity = lib.mkDefault "dark";
        image = lib.mkDefault ./../../../../assets/background.png;
        base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-macchiato.yaml";
        cursor = {
          package = pkgs.catppuccin-cursors.macchiatoTeal;
          name = "catppuccin-macchiato-teal-cursors";
          size = 22;
        };
        fonts = {
          monospace = {
            package = pkgs.nerd-fonts.jetbrains-mono;
            name = "JetBrainsMono Nerd Font";
          };
          serif = config.stylix.fonts.monospace;
          sansSerif = config.stylix.fonts.monospace;
          emoji = config.stylix.fonts.monospace;
        };
      };
    };
}
