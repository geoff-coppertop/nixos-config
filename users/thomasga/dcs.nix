let
  localFile = import ../../lib/local-file.nix;
in {
  # Launcher for the standalone DCS install made by tools/dcs-bootstrap.sh in
  # /games/dcs/prefix. The icon is the 256px one embedded in DCS.exe.
  xdg.desktopEntries.dcs = {
    name = "DCS World";
    comment = "Digital Combat Simulator (standalone, via umu/Proton)";
    exec = ''env WINEPREFIX=/games/dcs/prefix GAMEID=umu-dcs PROTONPATH=GE-Proton WINEDLLOVERRIDES=wbemprox=n umu-run "/games/dcs/prefix/drive_c/Program Files/Eagle Dynamics/DCS World/bin/DCS.exe"'';
    icon = "${localFile {path = ./files/dcs.png;}}";
    categories = ["Game"];
    terminal = false;
  };
}
