let
  t = import ../../../users/thomasga/tiling-shell-layouts.nix;
  lg = [
    (t.rows "LG 66-33" [0.67 0.33])
    (t.rows "LG 50-50" [0.5 0.5])
  ];
  ids = map (l: l.id);
in {
  imports = [../../../users/thomasga/tiling-shell-monitors.nix];

  dconf.settings."org/gnome/shell/extensions/tilingshell" = {
    layouts-json = builtins.toJSON (t.samsung ++ lg);
    sync-layout-across-workspaces = true;
  };

  xdg.configFile."tiling-shell/monitors.json".text = builtins.toJSON {
    rules = [
      {
        vendor = "SAM";
        product = "Odyssey G91F";
        layout = "Samsung 25-50-25";
        layouts = ids t.samsung;
      }
      {
        vendor = "GSM";
        product = "LG ULTRAGEAR";
        layout = "LG 66-33";
        layouts = ids lg;
      }
    ];
    fallback = "Samsung 25-50-25";
  };
}
