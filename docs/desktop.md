# Desktop

Which layer owns a graphical application, and how a user's desktop looks.

What the *machine* provides — which desktop environment runs, audio,
idle/suspend policy, the dev toolchain — is
[docs/workstation.md](workstation.md). This doc is the personal layer on top.
The layering rule it applies is
[docs/architecture.md § Placement Rule](architecture.md#placement-rule).

## Application Policy

### Making GUI apps optional per user

Do not install apps like VS Code, Firefox, or Chrome globally if you want them to
appear only for users who choose them.

1. Keep them out of the global desktop profile.
2. Add them in the relevant user module.
3. If several users may want them, factor them into a reusable opt-in module
   under `users/common/`.

```nix
{pkgs, ...}: {
  programs.firefox.enable = true;
  home.packages = [pkgs.firefox];
}
```

### Current ownership

| File | Owns |
| --- | --- |
| `profiles/desktop/gnome.nix` | GNOME, GDM, system dconf settings — active only when `custom.desktop.environment = "gnome"` |
| `profiles/desktop/hyprland.nix`, `profiles/desktop/greetd.nix` | Hyprland (UWSM) and its greetd/tuigreet login — active only when `custom.desktop.environment = "hyprland"` |
| `profiles/desktop/printing.nix` | CUPS printing, DE-independent |
| `profiles/desktop/audio.nix` | pipewire |
| `profiles/desktop/power.nix` | logind idle inhibitor |
| `modules/gaming.nix` | Steam |
| `profiles/common/base.nix` | Core system policy |
| `flake.nix` | Unfree package policy needed by Chrome, Steam, and Bambu Studio |
| `users/common/gui-apps.nix` | Firefox, Fedora Media Writer, Bitwarden, Chrome, Signal Desktop, for any user importing it |
| `users/thomasga/desktop.nix` | Opts `thomasga` into that shared GUI set on desktop machines |
| `users/thomasga/desktop-common.nix` | DE-neutral home bits: wallpaper decode, avatar, Steam-shortcut cleanup, launcher hygiene — loaded regardless of the selected desktop |
| `users/thomasga/hyprland/` | The Hyprland session, one file per concern: compositor and keybinds, Waybar, swaync, hyprlock/hypridle, Vicinae, hyprpaper, hyprpolkitagent. All gated on the selected desktop through `wayland.windowManager.hyprland.enable`, set in `default.nix` |
| `users/thomasga/vscode.nix` | VS Code through home-manager rather than the system profile |
| `users/thomasga/easyeffects.nix` | EasyEffects EQ for the Framework 13 speakers |
| `users/thomasga/orca-slicer.nix` | OrcaSlicer, the 3D-print slicer GUI |
| `users/thomasga/bambu-studio.nix` | Bambu Studio, the 3D-print slicer GUI, from nixpkgs |
| `users/thomasga/kicad.nix` | KiCad, the EDA suite, from nixpkgs |
| `users/thomasga/onlyoffice.nix` | ONLYOFFICE Desktop Editors, default for OOXML/legacy MS/ODF files |

## Theme, Background, And Desktop Preferences

Per-user desktop appearance belongs under that user's home-manager config, not
in the system desktop profile.

- Put wallpaper files under `users/<name>/files/`.
- Link them into the home directory with `home.file` from a user module.
- Set dark mode, accent color, and wallpaper through the desktop environment's
  settings mechanism in a user module — today, GNOME's `dconf.settings`, as in
  `users/thomasga/gnome.nix`.

If the source wallpaper format is not one the desktop environment reliably
consumes directly, keep the upstream source in the repo and convert it during
the home-manager build.

For `thomasga` the concrete setup is:

- Source asset: `users/thomasga/files/wallpapers/space-shuttle.jxl`
- Conversion (DE-neutral): `users/thomasga/desktop-common.nix`
- GNOME settings: `users/thomasga/gnome.nix`
- Resulting linked wallpaper: `~/Pictures/Wallpapers/space-shuttle.png`

`users/thomasga/desktop-common.nix` converts the checked-in Fedora `.jxl` source
to `.png` with `pkgs.libjxl` and links it to a stable path so any desktop
environment's config can point at it without redoing the conversion.
`users/thomasga/gnome.nix` points both `picture-uri` and `picture-uri-dark` at
that generated PNG, avoiding any reliance on runtime JPEG XL wallpaper support.

Any new local asset file under `users/` — an avatar, a wallpaper, a static
image handed to `.source` or interpolated into a builder — must be wrapped
with `lib/local-file.nix` rather than passed as a bare path literal; see
[docs/architecture.md § Local Files As Build Inputs](architecture.md#local-files-as-build-inputs)
for why. `users/thomasga/account.nix`'s `avatar` and
`users/thomasga/desktop-common.nix`'s wallpaper conversion are the existing
examples.

System-wide dark mode is `custom.appearance.darkMode`, defined in
`users/common/appearance.nix`.

## draw.io And Obsidian

`users/thomasga/drawio.nix` installs `pkgs.drawio` (the standalone draw.io
desktop app) alongside Obsidian, and registers `*.drawio`/`*.dio` as a
shared-mime-info type (`application/vnd.jgraph.mxfile`) so file managers and
"Open With" dialogs default those extensions to draw.io instead of treating them
as plain XML.

Editing `.drawio` diagrams *inside* Obsidian notes requires the community plugin
"draw.io" (id `drawio`, by somesanity —
[somesanity/draw-io-obsidian](https://github.com/somesanity/draw-io-obsidian),
listed at
[community.obsidian.md/plugins/drawio](https://community.obsidian.md/plugins/drawio)).
It runs a bundled local Express server to edit diagrams fully offline. Its build
artifacts are published only as GitHub release assets, not committed to the repo,
so it is not vendored declaratively here.

Install it once per vault through Obsidian's UI: **Settings → Community plugins →
Browse**, search "draw.io", install, enable. Obsidian owns
`.obsidian/community-plugins.json` from then on — it rewrites the file live as
plugins are toggled — so this repo intentionally does not manage that file.
Managing it would clobber plugin state on every `nixos-rebuild switch`.

## OrcaSlicer

`users/thomasga/orca-slicer.nix` installs the native desktop slicer GUI on enterprise-d. Printer profiles and network-plugin settings live in `~/.config/OrcaSlicer`, configured through the app's own first-run wizard — same as other account-bound apps here (Signal, Discord, Bitwarden).

Separate from the OrcaSlicer *sidecar* on `reliant` (`custom.bambuddy.slicerSidecar`): a headless, patched CLI in a container for Bambuddy's server-side slicing, no GUI, no shared config with this desktop package.

nixpkgs' `orca-slicer` references its icon by theme name, not a path, and ships no scalable SVG — only hicolor PNGs, which don't resolve through the home-manager profile, so GNOME falls back to a generic icon. `users/thomasga/orca-slicer.nix` overrides the `.desktop` entry (same XDG_DATA_DIRS trick as draw.io/Signal) to point `icon` at the PNG directly.

`users/thomasga/orca-slicer.nix` pulls the package from `pkgs/orca-slicer.nix` rather than `pkgs.orca-slicer` directly — it adds reliant's Bambuddy virtual-printer CA to OrcaSlicer's trusted-CA bundle so its Bambu network plugin accepts the virtual printer's TLS certificate (staleness caveat in that file's comments).

## Bambu Studio

`users/thomasga/bambu-studio.nix` pulls `pkgs.bambu-studio` from nixpkgs (via `pkgs/bambu-studio.nix`, same cert-trust override as OrcaSlicer — see § OrcaSlicer above) rather than the Flatpak this repo used before nixpkgs carried a native package. The same file seeds `~/.config/BambuStudio/BambuStudio.conf`'s `dark_color_mode` key on activation, since Bambu Studio ignores the XDG color-scheme portal `custom.appearance.darkMode` otherwise relies on — that file (JSON, unlike OrcaSlicer's `.ini`) doesn't exist until the app's first launch, so the seed only takes effect on the next `home-manager switch` after that.

Separate from the BambuStudio *sidecar* on `reliant` (`custom.bambuddy.slicerSidecar.bambuStudio`): a headless CLI image for Bambuddy's server-side slicing, no GUI, no shared config with this desktop package.

## EasyEffects (Framework Speaker EQ)

`users/thomasga/easyeffects.nix` enables `services.easyeffects` (home-manager)
as a per-user systemd service, sitting on top of pipewire
(`profiles/desktop/audio.nix`) to globally EQ the Framework 13's thin,
down-firing speakers. It relies on `programs.dconf.enable = true`, already set
system-wide by `profiles/desktop/gnome.nix`.

Four community presets from
[ceiphr/ee-framework-presets](https://github.com/ceiphr/ee-framework-presets)
(`gracefu`, `kieran_levin`, `lappy_mctopface`, `philonmetal`) are fetched with
`pkgs.fetchurl`, pinned to a commit and content-hashed, and written straight to
`xdg.dataFile."easyeffects/output/<name>.json"` — matching the pattern used
elsewhere in this repo for third-party sources (`pkgs/search-light.nix`,
`pkgs/framework-control.nix`) rather than vendoring a copy of someone else's
files into git. To pick up an upstream preset change, bump the `rev` and the
corresponding `hash` in `users/thomasga/easyeffects.nix` together.

`lappy_mctopface` (tuned for on-lap use) loads at login via
`services.easyeffects.preset`; `kieran_levin` (flat, tuned for on-a-table use)
is the recommended alternative. Switch between them anytime from the
EasyEffects UI's preset dropdown — the daemon reloads without a rebuild. The
repo's "louder" preset variants were intentionally left out: upstream notes
they can introduce ~1ms audio artifacts on pause/play.

`users/thomasga/gnome.nix` also lists
`"eepresetselector@ulville.github.io"` in `enabled-extensions`, turning on the
top-panel preset switcher packaged in `pkgs/eepresetselector.nix` (see
`docs/workstation.md` for the packaging side) — a faster way to swap between
the four presets above than opening the EasyEffects UI. Its default
keybindings (`<Control><Super>o`/`i`/`b` to cycle output/input presets and
toggle global bypass) don't collide with anything else this repo sets, so no
per-extension dconf settings block was added; defaults are left as-is.

## Known Gotchas

- **VS Code launches with `disable-hardware-acceleration = true`.** amdgpu
  invalidates GPU context on hibernate resume, crashing VS Code's Chromium GPU
  process (SIGTRAP); no upstream issue is cited, just "until fixed upstream" —
  see `users/thomasga/vscode.nix:34`.
- **Signal's `.desktop` entry launches with `--disable-gpu`.** Same amdgpu crash as VS Code above, worked around by overriding the upstream entry; no upstream issue cited — see `users/common/gui-apps.nix`.
- **QGroundControl is built with `-Werror` stripped.** Upstream v4.4.5 hardcodes `-Werror` for GCC in `QGCCommon.pri`, and the newer GCC in nixpkgs warns on its sources (e.g. `-Wcalloc-transposed-args`), failing the build; no upstream issue cited — see `users/common/gui-apps.nix`. Drop the override once nixpkgs builds it clean.
- **OrcaSlicer's `.desktop` entry is overridden to set `icon` to a store
  path.** Upstream references its icon by theme name and ships no scalable
  SVG; hicolor lookup by name doesn't resolve through the home-manager
  profile, so the app grid shows a generic icon otherwise — see
  `users/thomasga/orca-slicer.nix`.
- **Bambu Studio has the same `.desktop` icon issue and fix as OrcaSlicer
  above** — see `users/thomasga/bambu-studio.nix`.
- **`GDK_BACKEND=x11` (`lib/trust-printer-ca.nix`) doesn't cover the Device
  tab's printer-selector dropdown**, only the dialog it targets; collapse
  it to dismiss.
- **Each slicer's own dark-mode setting only themes its own panels, not
  GTK chrome** — `GTK_THEME=Adwaita:dark` (`lib/trust-printer-ca.nix`)
  covers the rest.
- **Bambu Studio's Home/Library screen stays light regardless of dark
  mode** — it's an embedded bambulab.com webview, unthemed by
  `dark_color_mode`.
- **Hyprland 0.57 reads only `hyprland.lua`, ignoring `hyprland.conf`**, so `configType` is pinned to `"lua"` in `users/thomasga/hyprland/compositor.nix`. A hyprlang file is silently replaced by an autogenerated default config.
- **tuigreet lists both `hyprland` and `hyprland-uwsm` sessions.** Pick the UWSM one; `--remember-user-session` keeps the choice per user after that.
- **The `hyprlock` PAM service has `fprintAuth` off** (`profiles/desktop/hyprland.nix`): fprintAuth defaults on wherever fprintd is enabled, and hyprlock already runs fprintd in parallel with the password (`users/thomasga/hyprland/lock.nix`).
