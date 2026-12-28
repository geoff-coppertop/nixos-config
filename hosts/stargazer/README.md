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

- **GPU:** NVIDIA open kernel modules (`hardware.nvidia.open = true`) — the recommended path for Ada. 32-bit GL for Proton comes from `custom.gaming.enable`.
- **Disks:** disk 1 (1 TB) is NixOS root/home (LUKS → LVM → 16 GB swap + btrfs `@`/`@home`); disk 2 (2 TB) is the game library at `/games` (LUKS → btrfs). Both share the install passphrase. No hibernation, so no resume device.

## Provisioning

Run in order on the machine after the first boot.

### 1. Enrol the host key and wire up secrets

Secrets are enrolled, rekeyed, and enabled, and the SSH login and host keys are pinned in `lib/ssh-hosts.nix` (see [docs/secrets.md](../../docs/secrets.md)).

### 2. TPM auto-unlock and Secure Boot

Confirm the board exposes a TPM2 (fTPM in BIOS), then enrol **both** LUKS devices — same command as enterprise-d, once per disk:

```bash
sudo systemd-cryptenroll /dev/disk/by-partlabel/disk-main-root   --tpm2-device=auto --tpm2-pcrs=0,1,3,7
sudo systemd-cryptenroll /dev/disk/by-partlabel/disk-games-games --tpm2-device=auto --tpm2-pcrs=0,1,3,7
```

Reboot; both should unlock with no prompt (root in initrd, the games disk in stage 2). The install passphrase stays as the fallback. If the board has no usable TPM2, drop `custom.tpmLuks.enable` and unlock root by passphrase.

Secure Boot (`custom.secureBoot.enable`): finish enrolment per [docs/provisioning.md § Step 6](../../docs/provisioning.md).

### 3. The 2 TB games disk

No keyfile — it uses the install passphrase and TPM (above). Permissions are declarative: `systemd.tmpfiles.rules` in `configuration.nix` keeps `/games` group-writable (`root:users`, `2775`), not owned by one account. Once unlocking, add `/games` as a Steam library folder.

## Games

Steam + Proton covers ACC, Le Mans Ultimate, Ghost of Tsushima, Last Caretaker, Derail Valley, Parkitect, and Stormworks with no per-title config; DCS is the exception below, and Known Gotchas lists per-title launch options. F1 25 does not start: EA Javelin anti-cheat blocks Proton.

## DCS, VoiceAttack, VAICOM

DCS is the standalone Eagle Dynamics build; VoiceAttack is the Steam build; VAICOM Pro is installed separately (it loads inside VoiceAttack). These live in **separate** Wine prefixes and still work, because VAICOM talks to DCS over UDP localhost, which crosses prefixes.

1. Run `tools/dcs-bootstrap.sh install ~/Downloads/DCS_World_web.exe` to create the prefix in `/games/dcs/prefix` and run ED's installer; its header lists the `update`, `repair` and `cleanup` modes.
2. Install VoiceAttack from Steam (its own Proton prefix).
3. Install VAICOM Pro; symlink DCS's `Saved Games\DCS\Scripts` into the path it writes so it can drop its export hook. VAICOM↔DCS uses UDP ports 33333/33334/33491/33492/44111.
4. VR: start WiVRn before DCS (why: `modules/vr/default.nix`). Validate voice and VR together last; this stack may need re-tuning after DCS updates.

**VoiceAttack for other games:** keypress macros only reach apps in its own prefix; network plugins like VAICOM reach any.

### DCS troubleshooting

From the [hoggit wiki](https://wiki.hoggitworld.com/view/DCS_on_linux) (March 2026), minus the fixes `tools/dcs-bootstrap.sh` applies:

- **"Authorization error 500" on login.** DCS checks the system clock against the timezone reported for your IP. If the clock is off, fix it before retrying — this is not a DCS or Wine bug.
- **A controller doesn't show up in DCS** but does in a controller tester: udev isn't tagging it as a joystick. Add a `services.udev.extraRules` rule for its `idVendor`/`idProduct` setting `ENV{ID_INPUT_JOYSTICK}="1"`; the SIMAGIC base doesn't need one.
- **F-16C RWR shows an opaque square over the priority contact.** Re-exporting the texture fixes it but fails the multiplayer integrity check.
- **AH-64 crashes on load:** the prefix lacks `Segoe UI Symbol` (`seguisym.ttf` in `drive_c/windows/Fonts/`), which you have to source yourself.

## DCS VR benchmarking

`dcs-bench` (`users/thomasga/dcs-bench.nix`) scores a DCS settings change by how often DCS misses a headset refresh. Start the WiVRn dashboard with `env XRT_APP_FRAME_LAG_LOG_AS_LEVEL=warn wivrn-dashboard` so WiVRn logs late frames, connect the headset, then:

```bash
dcs-bench profile save baseline   # named copy of options.lua; also list, use, diff
dcs-bench run baseline            # launches DCS; sit in the test scene ≥60 s, then quit
dcs-bench compare                 # all runs, with each run's options.lua changes
```

A run launches DCS with `OXR_FRAME_TIMING_SPEW=1`, logs `nvidia-smi` every 500 ms, and stores everything under `~/.local/share/dcs-bench/runs/`. Its headline number, **missed %**, is the share of refreshes where WiVRn's predicted display time jumped by more than one period, i.e. the previous frame was shown again. It scores the longest stretch between load gaps (>1 s without a frame), minus its first 10 s; `dcs-bench analyze <run> --window START:END` re-scores a chosen stretch. The test scene is the F/A-18 on the Supercarrier deck, where the stutter shows. On 2026-12-12 it measured 7.5% missed, 83 fps at 90 Hz, GPU 89% busy and 14.1 GB VRAM.

Open work:

- `analyze` and `compare` are tested against that hand-assembled run; `dcs-bench run` itself has not done a full run yet.
- `--proton` defaults to `GE-Proton` (newest), like the launcher. GE-Proton11-18 crashed DCS at startup once (`ACCESS_VIOLATION` in `dx11backend.dll`) where 11-17 ran; until that is retested, pass `--proton ~/.local/share/Steam/compatibilitytools.d/GE-Proton11-17-x86_64`.
- Settings to test one at a time: water, terrain object shadows, volumetric lights, cockpit global illumination.

## SimHub and SimHaptic

- **SimHub** runs under Proton with `dotnet48` (protontricks); serial devices work via the `dialout` group.
- **SimHaptic** runs under Wine with a DCS export hook in `Saved Games`; route its audio to the bass-shaker PipeWire sink.

## Boot Theme

The "circle" theme from pack_1 of [adi1090x/plymouth-themes](https://github.com/adi1090x/plymouth-themes), packaged in `circle-plymouth.nix`. Early KMS and the `quiet splash` setup follow [enterprise-d's](../enterprise-d/README.md#boot-theme), with the NVIDIA modules in `nvidia.nix`.

## SIMAGIC wheelbase

Force feedback is the out-of-tree `simagic-ff` module (`custom.simagic.enable`). It needs wheelbase firmware **post-v159 / Simpro v2**, flashed from Windows or a USB-passthrough VM (Sim Pro Manager doesn't run under Wine). If Proton doesn't see the base as a wheel, hint SDL:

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

`custom.gameStreaming.enable` (`modules/game-streaming.nix`) runs nixpkgs' `services.sunshine` with GNOME portal capture (it asks for screen-sharing permission once), and `thomasga` is in `uinput` for virtual input. Pair from the Apple TV's Moonlight app with "Add Host Manually", then enter its PIN in Sunshine's web UI: the "Sunshine" app-grid icon opens it.

Streams show the Samsung, switched to the client's resolution as primary with the LG unchanged beside it, or the LG turned landscape when the KVM has the Samsung; `stream-display.nix` keeps Big Picture full-screen on it, and quitting the app in Moonlight restores the desk. The portal grant names its monitors, so the first stream in each KVM state asks for screen sharing on the desk. A KVM switch mid-stream drops the stream. After a Sunshine crash, run `stream-display stop`. Moonlight's apps are declared in `stream-apps.nix`, so Sunshine's web UI cannot edit them.

## Known Gotchas

- **House of the Dying Sun** needs the Steam launch option `TZ=America/Regina %command%`: its Unity 5.4 runtime renders black (`Can't get timezone name` in its `output_log.txt`) on `America/Edmonton`, which Proton's Wine cannot map since Alberta moved to permanent UTC−6 on 2026-11-01. Regina is UTC−6 year-round, so local time stays right.
- **Le Mans Ultimate in VR** needs the `GE-Proton10-34-LMU-hid_fixes-vr-bcrypt` compatibility tool (`modules/vr/lmu-proton.nix`) and that build's `files/lib/wine/x86_64-windows/d3dx11_43.dll` copied over `compatdata/2399420/pfx/drive_c/windows/system32/d3dx11_43.dll`: Wine's d3dx can't load the game's `.cur` VR cursor (`VRUI.cpp … D3DX11CreateTextureFromMemory … FATAL!!!` in `UserData/Log/trace*.txt`, [Proton#7512](https://github.com/ValveSoftware/Proton/issues/7512)), the build's builtin DLL works around it, and the prefix's native Microsoft copy overrides that builtin.
- **The 32-bit WiVRn client (`wivrn32` in `modules/vr/wivrn.nix`) drops `android-tools` from `buildInputs`:** nixpkgs keeps it even with `clientLibOnly`, where only the dashboard's `adb` would use it, and `pkgsi686Linux.android-tools` fails to build (bundled BoringSSL: "x86 assembly requires SSE2"). Drop the override once nixpkgs makes it conditional.
- **STAR WARS Galactic Racer** needs the Steam launch option `VKD3D_CONFIG=no_descriptor_heap %command%`: with vkd3d-proton's default descriptor heap, NVIDIA 620 drivers fault (Xid 13 `SKEDCHECK23_CONSTANT_BUFFER_SIZE`) once shaders finish compiling ([Proton#10228](https://github.com/ValveSoftware/Proton/issues/10228)).
- **Bambu Studio and OrcaSlicer run under Mesa zink on this host** (`zink` in `lib/trust-printer-ca.nix`, set by `users/thomasga/{bambu-studio,orca-slicer}.nix` for NVIDIA hosts): Bambu Studio's Prepare-tab 3D canvas renders solid grey on NVIDIA's GL driver, native Wayland or X11 ([BambuStudio#4669](https://github.com/bambulab/BambuStudio/issues/4669)), and OrcaSlicer's WebKit setup screen flashes.
- **Sunshine is built from an upstream master commit** (`pkgs/sunshine.nix`), not nixpkgs' v2026.914: that release's portal capture hangs every stream with a saved grant ([Sunshine#5750](https://github.com/LizardByte/Sunshine/issues/5750)) and repeats frames on NVIDIA ([#6228](https://github.com/LizardByte/Sunshine/pull/6228)). It is also built with `cudaSupport`: nixpkgs builds it without, so NVENC fails ("Cannot load libcuda.so.1") and Sunshine falls back to Vulkan encoding. Drop the master pin, not `cudaSupport`, once nixpkgs ships a newer release.
