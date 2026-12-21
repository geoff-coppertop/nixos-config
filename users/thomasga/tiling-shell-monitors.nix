{pkgs, ...}: let
  localFile = import ../../lib/local-file.nix;
  python = pkgs.python3.withPackages (ps: [ps.pygobject3]);
  # Same package the desktop profile installs; only its schema dir is used.
  schemaDir = "${pkgs.gnomeExtensions.tiling-shell}/share/gnome-shell/extensions/tilingshell@ferrarodomenico.com/schemas";
  script = localFile {path = ./files/tiling-shell-monitors.py;};
  helper = pkgs.writeShellScriptBin "tiling-shell-monitors" ''
    export GI_TYPELIB_PATH=${pkgs.glib.out}/lib/girepository-1.0
    export GIO_EXTRA_MODULES=${pkgs.dconf.lib}/lib/gio/modules
    export TILING_SHELL_SCHEMA_DIR=${schemaDir}
    exec ${python}/bin/python3 ${script} "$@"
  '';
in {
  home.packages = [helper];

  systemd.user.services.tiling-shell-monitors = {
    Unit = {
      Description = "Pick Tiling Shell layouts per monitor";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${helper}/bin/tiling-shell-monitors";
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
