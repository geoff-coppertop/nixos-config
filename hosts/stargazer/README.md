# stargazer

Gaming and sim desktop: Ryzen 5800X3D, 64 GB RAM, RTX 4080 Super, 1 TB + 2 TB NVMe, Quest 3 for VR. Linux-only (no Windows, no dual-boot).

## Machine Files

- Host entrypoint: `hosts/stargazer/configuration.nix`
- Hardware: `hosts/stargazer/hardware.nix`
- GPU (NVIDIA): `hosts/stargazer/nvidia.nix`
- Disk layout (two disks): `hosts/stargazer/disko.nix`
- Secrets: `hosts/stargazer/secrets.nix`
- Home entry: `hosts/stargazer/home/thomasga.nix`
- Flake entry: `flake.nix`

## Hardware Notes

- **GPU:** NVIDIA open kernel modules (`hardware.nvidia.open = true`) — the
  recommended path for Ada. 32-bit GL for Proton/SteamVR comes from
  `custom.gaming.enable`.
- **Disks:** disk 1 (1 TB) is NixOS root/home (LUKS → LVM → 16 GB swap + btrfs `@`/`@home`); disk 2 (2 TB) is the game library at `/games` (LUKS → btrfs). Both share the install passphrase. No hibernation, so no resume device.

## Provisioning

Run in order on the machine after the first boot.

### 1. Enrol the host key and wire up secrets

Secrets are enrolled, rekeyed, and enabled, and the SSH login and host keys are pinned in `lib/ssh-hosts.nix` (see [docs/secrets.md](../../docs/secrets.md)).

### 2. TPM auto-unlock and Secure Boot

Confirm the board exposes a TPM2 (fTPM in BIOS), then enrol **both** LUKS
devices — same command as enterprise-d, once per disk:

```bash
sudo systemd-cryptenroll /dev/disk/by-partlabel/disk-main-root   --tpm2-device=auto --tpm2-pcrs=0,1,3,7
sudo systemd-cryptenroll /dev/disk/by-partlabel/disk-games-games --tpm2-device=auto --tpm2-pcrs=0,1,3,7
```

(disko names partitions `<disk-type>-<disk-name>-<partition-name>`.)

Reboot; both should unlock with no prompt (root in initrd, the games disk in stage 2). The install passphrase stays as the fallback. If the board has no usable TPM2, drop `custom.tpmLuks.enable` and unlock root by passphrase.

Secure Boot (`custom.secureBoot.enable`, lanzaboote) — the installer generates
keys under `/etc/secureboot`; finish enrolment per
[docs/provisioning.md § Step 6](../../docs/provisioning.md) (rebuild, enrol keys
in firmware, turn Secure Boot on in UEFI).

### 3. The 2 TB games disk

No keyfile — it uses the install passphrase and TPM (above). Permissions are declarative: `systemd.tmpfiles.rules` in `configuration.nix` keeps `/games` group-writable (`root:users`, `2775`), not owned by one account. Once unlocking, add `/games` as a Steam library folder.

## Games

Steam + Proton covers ACC, F1 25, Le Mans Ultimate, Ghost of Tsushima, Last
Caretaker, Derail Valley, Parkitect, and Stormworks with no per-title config.
DCS is the exception below.

## DCS, VoiceAttack, VAICOM

DCS is the standalone Eagle Dynamics build; VoiceAttack is the Steam build;
VAICOM Pro is installed separately (it loads inside VoiceAttack). These live in
**separate** Wine prefixes and still work, because VAICOM talks to DCS over UDP
localhost, which crosses prefixes.

1. Run `tools/dcs-bootstrap.sh ~/Downloads/DCS_World_web.exe` — it creates DCS's
   own Proton prefix in `/games/dcs/prefix` and runs the ED installer. Log in and
   let it download, then launch "DCS World" from the app grid. For updates or
   repairs, pass the installed `DCS_updater.exe` instead.
2. Install VoiceAttack from Steam (its own Proton prefix).
3. Install VAICOM Pro; symlink DCS's `Saved Games\DCS\Scripts` into the path it
   writes so it can drop its export hook. VAICOM↔DCS uses UDP ports
   33333/33334/33491/33492/44111.
4. VR: launch DCS through WiVRn (OpenXR directly); ALVR → SteamVR is the fallback, and the path for games that need SteamVR. Validate voice and VR
   together last — this stack is the fragile part and may need re-tuning after
   DCS updates.

**VoiceAttack for other games:** its network plugins (VAICOM) reach other apps
over localhost, but keypress macros only reach apps in its own prefix. Driving a
different game by keypress needs that game in VoiceAttack's prefix or a second
VoiceAttack instance.

### DCS troubleshooting

From [wiki.hoggitworld.com/view/DCS_on_linux](https://wiki.hoggitworld.com/view/DCS_on_linux)
(confirmed current as of March 2026) — `tools/dcs-bootstrap.sh` already applies
the `WINEDLLOVERRIDES`/`d3dcompiler_47` fixes; these are the ones left to check
by hand:

- **"Authorization error 500" on login.** DCS checks the system clock against
  the timezone reported for your IP. If the clock is off, fix it before
  retrying — this is not a DCS or Wine bug.
- **A controller doesn't show up in DCS**, despite appearing in a generic
  controller tester. linux's udev may not be tagging it as a joystick. Fix
  with a udev rule matching the device (by name or `idVendor`/`idProduct` from
  `lsusb`) that sets `ENV{ID_INPUT_JOYSTICK}="1"`, e.g.
  `/etc/udev/rules.d/51-<device>.rules`, then `udevadm control --reload`. Only
  add this if a device actually fails to appear — the SIMAGIC wheelbase and
  most modern HOTAS hardware already self-identify correctly.
- **F-16C RWR shows an opaque square over the priority contact.** Fixable by
  re-exporting the affected texture, but that fix trips the multiplayer
  integrity check — not worth doing unless you're MP-averse on that module.
- **AH-64 crashes on load.** Known to be a missing `Segoe UI Symbol` font
  (`seguisym.ttf`) in the prefix's `drive_c/windows/Fonts/`. ED depends on a
  proprietary Microsoft font it hasn't licensed for this; sourcing the file
  is on you.

## SimHub and SimHaptic

- **SimHub** runs under Proton; install `dotnet48` into its prefix with
  protontricks. Bass shakers (sound card) and Arduino wind-sim/dashboards work
  on Linux — the user is in the `dialout` group for serial. Telemetry is UDP.
- **SimHaptic** (bass-shaker haptics) is a Wine app like the above: UDP
  telemetry plus a DCS export hook symlinked into `Saved Games`. Route its Wine
  audio output to the bass-shaker PipeWire sink (`wpctl`/`pactl`), separate from
  the headset.

## Boot Theme

The "circle" theme from pack_1 of [adi1090x/plymouth-themes](https://github.com/adi1090x/plymouth-themes), packaged in `circle-plymouth.nix`. Early KMS and the `quiet splash` setup follow [enterprise-d's](../enterprise-d/README.md#boot-theme), with the NVIDIA modules in `nvidia.nix`.

## SIMAGIC wheelbase

Force feedback is declarative — the out-of-tree `simagic-ff` module
(`custom.simagic.enable`). It requires wheelbase firmware **post-v159 /
Simpro v2**, flashed once from Windows or a USB-passthrough VM (Sim Pro Manager
needs raw USB and does not run under Wine). If Proton does not detect the base
as a wheel, hint SDL:

```bash
# find the base's VID:PID with lsusb, then, e.g.:
export SDL_JOYSTICK_WHEEL_DEVICES=0483:xxxx
```

## Discord cough button

One HOTAS button mutes **only** Discord's mic while held, so the squadron does
not hear DCS/VAICOM commands — the mic still reaches VoiceAttack (the source is
never muted). Provided by `users/thomasga/discord-cough-mute.nix`, a passive
evdev watcher (it does not grab the stick). It stays stopped until a button is bound; `--learn` saves the binding and a path unit then starts it. After rebinding, `systemctl --user restart discord-cough-mute`.

```bash
discord-cough-mute --learn      # press the button you want
```

VoiceAttack's own PTT is bound to the same physical button inside VoiceAttack.

## Apple TV streaming

`custom.gameStreaming.enable` runs the stock nixpkgs `services.sunshine`
module with `thomasga` in the `uinput` group (see `configuration.nix`) for
direct virtual-input access, and `capture = "kms"` pinned explicitly
(`modules/game-streaming.nix`) — auto-probing capture backends is what
triggered a GNOME RemoteDesktop portal prompt on every login. Pair from the
Apple TV's Moonlight app with "Add Host Manually".

## Known Gotchas

- **`pkgs/simagic-ff.nix` pins `rev = "master"` to a specific commit hash.**
  No tagged release exists upstream, so a future push to `master` will
  hash-mismatch the fixed-output derivation again — CI's build-job failure
  reports the correct SRI hash to paste in. See the code comment in
  `pkgs/simagic-ff.nix`.
- **SteamVR launched via ALVR's `vrmonitor.sh %command%` option runs in the Steam FHS env, not the Steam Runtime, and crashes on libraries nixpkgs' env omits** (Qt xcb plugin, `libSDL2`, CEF's NSS/ATK). `modules/vr/alvr.nix` adds them via `programs.steam.extraPackages`; re-sweep SteamVR's ELF `NEEDED` entries against the FHS rootfs after SteamVR updates.
- **ALVR is built from upstream `main` (`pkgs/alvr.nix`), not nixpkgs' v20.14.1**, whose driver crashes Steam when Steam's watchdog loads it. The Quest needs the matching `v21.0.0-dev17` nightly client APK; drop the override once a release ships the fix (see the comment in `pkgs/alvr.nix`).
