let
  localFile = import ../../lib/local-file.nix;
in {
  # Launcher for tools/dcs-bootstrap.sh's install; the icon is DCS.exe's own.
  xdg.desktopEntries.dcs = {
    name = "DCS World";
    comment = "Digital Combat Simulator (standalone, via umu/Proton)";
    exec = ''env WINEPREFIX=/games/dcs/prefix GAMEID=umu-dcs PROTONPATH=GE-Proton WINEDLLOVERRIDES=wbemprox=n umu-run "/games/dcs/prefix/drive_c/Program Files/Eagle Dynamics/DCS World/bin/DCS.exe"'';
    icon = "${localFile {path = ./files/dcs.png;}}";
    categories = ["Game"];
    terminal = false;
  };
}
