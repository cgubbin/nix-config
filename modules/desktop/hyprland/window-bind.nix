_: {
  flake.modules.homeManager."home-kit-features-desktop-hyprland-window-bind" =
    { lib, config, pkgs, ... }:
    {
      wayland.windowManager.hyprland.extraConfig = lib.mkIf (config.home-config.desktop.wayland.hyprland.enable && pkgs.stdenv.hostPlatform.isLinux) ''
        hl.bind("SUPER + SHIFT + Q", hl.dsp.window.close())
        hl.bind("SUPER + SHIFT + E", hl.dsp.exit())
        hl.bind("SUPER + S", hl.dsp.layout("togglesplit"))
        hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
        hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
        hl.bind("SUPER + SHIFT + SPACE", hl.dsp.window.float())
        hl.bind("SUPER + KP_Subtract", hl.dsp.layout("splitratio -0.25"))
        hl.bind("SUPER + SHIFT + KP_Subtract", hl.dsp.layout("splitratio -0.3333333"))
        hl.bind("SUPER + KP_Add", hl.dsp.layout("splitratio 0.25"))
        hl.bind("SUPER + SHIFT + KP_Add", hl.dsp.layout("splitratio 0.3333333"))
        hl.bind("SUPER + G", hl.dsp.group.toggle())
        -- SUPER+B launches the browser; keep group navigation distinct.
        hl.bind("SUPER + SHIFT + B", hl.dsp.group.next())
        hl.bind("SUPER + SHIFT + R", hl.dsp.group.prev())
        hl.bind("SUPER + SHIFT + G", hl.dsp.window.pin())
        for _, name in ipairs({ "U", "I", "O" }) do
          hl.bind("SUPER + " .. name, hl.dsp.workspace.toggle_special(name))
          -- SUPER+SHIFT+O is used by Org capture; avoid a duplicate binding.
          local move_mods = name == "O" and "SUPER + SHIFT + ALT + " or "SUPER + SHIFT + "
          hl.bind(move_mods .. name, hl.dsp.window.move({ workspace = "special:" .. name }))
        end
        local keys = {"KP_End", "KP_Down", "KP_Next", "KP_Left", "KP_Begin", "KP_Right", "KP_Home", "KP_Up", "KP_Prior", "KP_Insert"}
        for i, key in ipairs(keys) do
          hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
          hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = true }))
        end
        local workspaces = {"0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"}
        for _, key in ipairs(workspaces) do
          local digit = tonumber(key)
          local ws = digit and (digit == 0 and 10 or digit) or ("name:" .. key)
          hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = ws }))
          hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = ws, follow = false }))
          if key:match("^%d$") then
            hl.bind("SUPER + KP_" .. key, hl.dsp.focus({ workspace = ws }))
            hl.bind("SUPER + SHIFT + KP_" .. key, hl.dsp.window.move({ workspace = ws, follow = false }))
          end
        end
        for key, direction in pairs({ left = "l", right = "r", up = "u", down = "d", h = "l", l = "r", k = "u", j = "d" }) do
          hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = direction }))
          hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.swap({ direction = direction }))
          hl.bind("SUPER + CTRL + " .. key, hl.dsp.focus({ monitor = direction }))
          hl.bind("SUPER + CTRL + SHIFT + " .. key, hl.dsp.window.move({ monitor = direction }))
          hl.bind("SUPER + ALT + " .. key, hl.dsp.workspace.move({ monitor = direction }))
        end
        hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
        hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
      '';
    };
}
