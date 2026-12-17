# 8BitDo Ultimate Software V2 (32-bit Windows .NET app with its own runtime) in a per-user Wine prefix.
{pkgs}: let
  version = "1.40";
  wine = pkgs.wineWow64Packages.stable;

  app = pkgs.stdenvNoCC.mkDerivation {
    pname = "8bitdo-ultimate-software-app";
    inherit version;
    src = pkgs.fetchurl {
      url = "https://support.8bitdo.com/bd-uploads/files/ultimate_soft/8BitDo_Ultimate_Software_V2_Windows_V${version}.zip";
      hash = "sha256-sa55xZJdnNvoV2919wYFyND/XjVb8VLCWIGFNjw29+E=";
    };
    nativeBuildInputs = [pkgs.unzip];
    dontFixup = true;
    installPhase = ''
      mkdir -p $out/share/8bitdo-ultimate-software
      cp -r . $out/share/8bitdo-ultimate-software/
    '';
  };

  launcher = pkgs.writeShellApplication {
    name = "8bitdo-ultimate-software";
    runtimeInputs = [wine pkgs.coreutils];
    text = ''
      export WINEPREFIX="''${XDG_DATA_HOME:-$HOME/.local/share}/8bitdo-ultimate-software/prefix"
      dir="$WINEPREFIX/drive_c/8BitDo Ultimate Software V2"

      # (Re)build the prefix whenever Wine changes. The Mono/Gecko install prompts would block it unattended,
      # and the app bundles its own .NET runtime. winebus's SDL backend keeps the app from opening the controllers as raw HID.
      if [ "$(cat "$WINEPREFIX/.nix-wine" 2>/dev/null || true)" != "${wine}" ]; then
        mkdir -p "$WINEPREFIX"
        WINEDLLOVERRIDES="mscoree,mshtml=" wineboot -u
        wine reg add 'HKLM\System\CurrentControlSet\Services\winebus' /v 'Enable SDL' /t REG_DWORD /d 0 /f
        wineserver -k
        echo "${wine}" > "$WINEPREFIX/.nix-wine"
      fi

      # A writable copy: the app updates itself in place. Replaced when the pinned version changes.
      if [ "$(cat "$dir/.nix-version" 2>/dev/null || true)" != "${version}" ]; then
        rm -rf "$dir"
        cp -r --no-preserve=mode ${app}/share/8bitdo-ultimate-software "$dir"
        echo "${version}" > "$dir/.nix-version"
      fi

      exec wine "$dir/8BitDo Ultimate Software V2.exe"
    '';
  };

  desktopItem = pkgs.makeDesktopItem {
    name = "8bitdo-ultimate-software";
    desktopName = "8BitDo Ultimate Software V2";
    comment = "8BitDo controller firmware and settings (via Wine)";
    exec = "8bitdo-ultimate-software";
    icon = "input-gaming";
    categories = ["Settings" "HardwareSettings"];
  };
in
  pkgs.symlinkJoin {
    name = "8bitdo-ultimate-software-${version}";
    paths = [launcher desktopItem];
  }
