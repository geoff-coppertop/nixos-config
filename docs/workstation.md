# Workstation Capability

What a workstation-class machine provides: a graphical environment
(`profiles/desktop/`) and a development toolchain (`profiles/dev/`), plus the system
modules backing them.

This is machine capability, not personal preference — what the host *can do*, decided when the machine is defined. A person's own settings on top — theme, wallpaper, optional apps — are [docs/desktop.md](desktop.md). The layering rule is [docs/architecture.md § Placement Rule](architecture.md#placement-rule).

## What `profiles/desktop/` Provides

| File | Provides |
| --- | --- |
| `profiles/desktop/gnome.nix` | GNOME, GDM, system-wide dconf, and pruning of unwanted default applications — active only when `custom.desktop.environment = "gnome"` (declared in `modules/desktop.nix`) |
| `profiles/desktop/printing.nix` | CUPS printing — DE-independent, always on |
| `profiles/desktop/tiling-shell.nix` | Overlay patching `gnomeExtensions.tiling-shell` (monitor names, per-monitor layout lists) — see Known Gotchas |
| `profiles/desktop/audio.nix` | pipewire with ALSA/Pulse compatibility and rtkit |
| `profiles/desktop/update-notify.nix` | `update-notify` user timer (daily, and 3 minutes after login): one desktop notification naming every managed host with a staged update |

`update-notify` marks a host pending when `readlink -f /run/current-system` differs from `readlink -f /nix/var/nix/profiles/system` (what `system.autoUpgrade` staged), locally and over `ssh -o BatchMode=yes -o ConnectTimeout=5` to every other host in `lib/ssh-hosts.nix`, authenticating with `~/.ssh/id_ed25519` (`users/thomasga/ssh-key.nix`). Unreachable hosts are listed on a second line only when something is pending; all-current sends nothing. A pending `excelsior` gets an advisory `(ARM job in progress)` from ARM's `/json?mode=joblist`; a failed check adds nothing.

`modules/power.nix` (`custom.power`, set per host) is one half of the suspend/hibernate
design; the other half is `hosts/<machine>/power.nix`. They are documented
together as a single table in
[hosts/enterprise-d/README.md](../hosts/enterprise-d/README.md) — read both
before changing either.

## What `profiles/dev/` Provides

| File | Provides |
| --- | --- |
| `profiles/dev/containers.nix` | Podman with a `docker` shim, tuned for devcontainers |
| `profiles/dev/tools.nix` | Connect IQ SDK manager and a JDK; enables `custom.binCompat` |
| `profiles/dev/network-tools.nix` | `dnsutils` — `dig`/`nslookup`/`host` |
| `profiles/dev/android.nix` | `android-tools` — `adb` |

## Containers

`profiles/dev/containers.nix` runs Podman with `dockerCompat`, so tooling that
shells out to `docker` — notably the VS Code devcontainer CLI — works
unmodified. Three settings there are load-bearing, each set against a real failure:

- **`localhost` first in `registries.search`.** Podman must resolve
  locally-built images (tagged `localhost/<name>`) before querying external
  registries. Without it, the devcontainer `updateRemoteUserUID` build step
  triggers Podman's interactive short-name disambiguation prompt, because it
  passes a bare image name in its `FROM` that matches no local image exactly.
- **`short-name-mode = "disabled"`.** Stops Podman prompting at all; it tries
  each registry in order and takes the first match.
- **`engine.image_default_format = "docker"`.** The devcontainer CLI's
  `updateRemoteUserUID` Dockerfile uses the `SHELL` instruction, which the OCI
  format does not support and silently ignores with a warning.

## Connect IQ SDK (Garmin)

`profiles/dev/tools.nix` installs `connect-iq-sdk-manager` (a non-interactive Go CLI
replacement for Garmin's broken Electron/webkit2gtk SDK Manager GUI —
[lindell/connect-iq-sdk-manager-cli](https://github.com/lindell/connect-iq-sdk-manager-cli))
and a JDK, since the SDK's `monkeyc` compiler is a Java app.

Three things are automated so a fresh machine needs no interactive setup:

- `users/thomasga/connect-iq.nix` creates `~/.Garmin/ConnectIQ/Sdks` and accepts
  Garmin's SDK license agreement on first home-manager activation.
- `users/thomasga/shell.nix` adds the currently selected SDK's `bin/` to `PATH` on
  fish startup, so `monkeyc` is available without a manual export and stays
  correct across `sdk set <version>` switches.
- `modules/bin-compat.nix` (`custom.binCompat.enable`) symlinks `/bin/bash`, which
  `monkeyc`'s shebang expects and NixOS does not provide by default.

Manage SDK versions and devices with:

```bash
connect-iq-sdk-manager sdk list
connect-iq-sdk-manager sdk download <version>
connect-iq-sdk-manager sdk set <version>
connect-iq-sdk-manager device download
```

## Plymouth Boot Theme

Boot themes are host-specific, so each host's README documents its own ([enterprise-d](../hosts/enterprise-d/README.md#boot-theme), [stargazer](../hosts/stargazer/README.md#boot-theme)).

## Bambu Lab Printer Discovery (SSDP)

`custom.bambuSlicer.enable` (`modules/bambu-slicer.nix`) opens inbound UDP 2021 on the discovering host — what OrcaSlicer/Bambu Studio use to find Bambu Lab printers via SSDP, Bambuddy's virtual printer on `reliant` included. It defaults on when a home-manager user installs a slicer built by `lib/trust-printer-ca.nix`; set it `false` to opt out. Confirmed against [ClusterM/open-bamboo-networking#89](https://github.com/ClusterM/open-bamboo-networking/issues/89) and the Bambu Lab wiki's port table.

## USB Debug Probes (udev)

`custom.debugProbes.enable` (`modules/debug-probes.nix`) installs udev rules for
common USB JTAG/SWD debug probes — ST-Link, J-Link, FTDI-based adapters, and
CMSIS-DAP compatible devices, which includes the Raspberry Pi Debug Probe. The
rules themselves live in `modules/udev-rules/69-probe-rs.rules`, a verbatim copy
of the [probe-rs](https://probe.rs/)/OpenOCD project's udev rules (the same file
is also kept in the `helicopter-collective` repo's `.devcontainer/`), and are
loaded via `services.udev.packages` — **not** `services.udev.extraRules`. The
module also creates the `plugdev` group, the rules' `GROUP="plugdev"` fallback,
and `thomasga` is a member of it via `hosts/enterprise-d/configuration.nix`.

The rules file is embedded via `lib/local-file.nix`, not a bare path interpolation, as is any new static asset under `profiles/dev/` or `profiles/desktop/` — see [docs/architecture.md § Local Files As Build Inputs](architecture.md#local-files-as-build-inputs).

### Why `services.udev.packages` and not `extraRules`

This file's own name matters. It is called `69-probe-rs.rules` upstream
specifically so it sorts *before* systemd's own
`70-uaccess.rules`/`73-seat-late.rules`. Those files only queue the `uaccess`
ACL-granting builtin if a device is already `TAG=="uaccess"` at the point they
are evaluated, and udev processes all rule files in one linear pass sorted by
filename.

`services.udev.extraRules` merges its content into a single generated file always
named `99-local.rules`, which sorts *after* 73 — silently breaking the ACL grant
on every first-ever enumeration of a device, since our `TAG+="uaccess"`
assignment would run too late to be seen. `services.udev.packages` preserves each
file's own name in `/etc/udev/rules.d/`, restoring the intended ordering.

### Why the rules must live on the host

Embedded-dev devcontainers bind-mount the host's `/dev/bus/usb` and rely on `--userns=keep-id`, so permission checks hit the host's own device node: whatever host udev grants `thomasga` (`plugdev`, the `TAG+="uaccess"` ACL) is what the container gets.

## Known Gotchas

- **`services.printing.package` patches CUPS 2.4.20.** Its temporary-queue creation gives every DNS-SD printer the device URI `://`, so none can be added; see the code comment in `profiles/desktop/printing.nix`.
- **`services.printing.browsed.package` patches cups-browsed 2.1.1.** It deletes a printer's queue as soon as its DNS-SD services are withdrawn (e.g. on resume) and doesn't re-create it if the printer can't be reached yet; see the code comment in `profiles/desktop/printing.nix`.
- **`gnomeExtensions.tiling-shell` 18.0 loses panel-menu monitor names.** A layouts redraw re-labels rows "Monitor N"; patched in `profiles/desktop/tiling-shell.nix`, upstream PR <https://github.com/domferr/tilingshell/pull/651>.
- **`gnomeExtensions.tiling-shell` has no per-monitor layout list.** Patched so the panel menu, Snap Assist and layout cycling show only the `layouts` ids in `~/.config/tiling-shell/monitors.json` for a matching monitor; see `profiles/desktop/tiling-shell.nix`, upstream issue <https://github.com/domferr/tilingshell/issues/357>.
