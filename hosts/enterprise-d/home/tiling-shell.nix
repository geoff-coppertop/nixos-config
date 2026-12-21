let
  t = import ../../../users/thomasga/tiling-shell-layouts.nix;
in {
  imports = [../../../users/thomasga/tiling-shell-monitors.nix];

  dconf.settings."org/gnome/shell/extensions/tilingshell" = {
    layouts-json = builtins.toJSON (t.samsung
      ++ [
        {
          id = "Laptop 100";
          tiles = [
            {
              x = 0;
              y = 0;
              width = 1;
              height = 1;
              groups = [];
            }
          ];
        }
      ]);
    sync-layout-across-workspaces = true;
  };

  xdg.configFile."tiling-shell/monitors.json".text = builtins.toJSON {
    rules = [
      {
        builtin = true;
        layout = "Laptop 100";
        layouts = ["Laptop 100" "50-50 columns"];
      }
      {
        vendor = "SAM";
        product = "Odyssey G91F";
        layout = "Samsung 25-50-25";
        layouts = map (l: l.id) t.samsung;
      }
    ];
    fallback = "Samsung 25-50-25";
  };
}
