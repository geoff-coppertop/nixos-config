{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib.generators) mkLuaInline;

  mod = "SUPER";
  wpctl = "${pkgs.wireplumber}/bin/wpctl";
  brightnessctl = lib.getExe pkgs.brightnessctl;

  # One hl.bind(keys, dispatcher[, options]) call; home-manager renders a
  # list of _args attrsets as one call each, in order.
  mkBind = keys: dispatcher: options: {
    _args = [keys (mkLuaInline dispatcher)] ++ lib.optional (options != null) options;
  };
  exec = cmd: "hl.dsp.exec_cmd(${builtins.toJSON cmd})";

  workspaces = builtins.genList (i: i + 1) 9;
  held = {
    locked = true;
    repeating = true;
  };
in {
  config = lib.mkIf config.wayland.windowManager.hyprland.enable {
    wayland.windowManager.hyprland = {
      # Installed by programs.hyprland in profiles/desktop/hyprland.nix, which
      # also provides the portal.
      package = null;
      portalPackage = null;

      # Hyprland 0.57 reads only hyprland.lua and ignores hyprland.conf, so
      # hyprlang output is dead config. home-manager's default follows
      # home.stateVersion; pinned so a stateVersion change cannot flip it.
      configType = "lua";

      # UWSM owns the session targets; home-manager's own would conflict.
      systemd.enable = false;

      settings = {
        # Same panel and scale as the old GNOME monitors.xml.
        monitor = {
          output = "eDP-1";
          mode = "preferred";
          position = "auto";
          scale = 2;
        };

        config.input = {
          kb_layout = "us";
          natural_scroll = true;
          touchpad.natural_scroll = true;
        };

        gesture = {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        };

        bind =
          [
            (mkBind "${mod} + Return" (exec "ghostty") null)
            (mkBind "${mod} + Space" (exec "vicinae toggle") null)
            (mkBind "${mod} + Q" "hl.dsp.window.close()" null)
            (mkBind "${mod} + F" "hl.dsp.window.fullscreen()" null)
            (mkBind "${mod} + V" "hl.dsp.window.float({ action = \"toggle\" })" null)
            (mkBind "${mod} + L" (exec "loginctl lock-session") null)
            (mkBind "${mod} + SHIFT + E" (exec "uwsm stop") null)
            (mkBind "${mod} + left" "hl.dsp.focus({ direction = \"left\" })" null)
            (mkBind "${mod} + right" "hl.dsp.focus({ direction = \"right\" })" null)
            (mkBind "${mod} + up" "hl.dsp.focus({ direction = \"up\" })" null)
            (mkBind "${mod} + down" "hl.dsp.focus({ direction = \"down\" })" null)
            (mkBind "${mod} + mouse:272" "hl.dsp.window.drag()" {mouse = true;})
            (mkBind "${mod} + mouse:273" "hl.dsp.window.resize()" {mouse = true;})
            (mkBind "XF86AudioRaiseVolume" (exec "${wpctl} set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+") held)
            (mkBind "XF86AudioLowerVolume" (exec "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-") held)
            (mkBind "XF86AudioMute" (exec "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle") {locked = true;})
            (mkBind "XF86MonBrightnessUp" (exec "${brightnessctl} set 5%+") held)
            (mkBind "XF86MonBrightnessDown" (exec "${brightnessctl} set 5%-") held)
          ]
          ++ map (n: mkBind "${mod} + ${toString n}" "hl.dsp.focus({ workspace = ${toString n} })" null) workspaces
          ++ map (n: mkBind "${mod} + SHIFT + ${toString n}" "hl.dsp.window.move({ workspace = ${toString n} })" null) workspaces;
      };
    };
  };
}
