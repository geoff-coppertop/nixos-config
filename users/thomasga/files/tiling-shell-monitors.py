import json
import os
import sys

import gi

gi.require_version("Gio", "2.0")
gi.require_version("GLib", "2.0")
from gi.repository import Gio, GLib

SCHEMA = "org.gnome.shell.extensions.tilingshell"
WINDOW_US = 3 * 1000 * 1000
RULES = os.path.join(
    os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")),
    "tiling-shell",
    "monitors.json",
)

source = Gio.SettingsSchemaSource.new_from_directory(
    os.environ["TILING_SHELL_SCHEMA_DIR"],
    Gio.SettingsSchemaSource.get_default(),
    False,
)
settings = Gio.Settings.new_full(source.lookup(SCHEMA, False), None, None)
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
window_end = 0


def display_state():
    return bus.call_sync(
        "org.gnome.Mutter.DisplayConfig",
        "/org/gnome/Mutter/DisplayConfig",
        "org.gnome.Mutter.DisplayConfig",
        "GetCurrentState",
        None,
        None,
        Gio.DBusCallFlags.NONE,
        -1,
        None,
    ).unpack()


def layout_for(rules, spec, builtin):
    _connector, vendor, product, _serial = spec
    for rule in rules["rules"]:
        if rule.get("builtin"):
            if builtin:
                return rule["layout"]
        elif rule.get("vendor") == vendor and rule.get("product") == product:
            return rule["layout"]
    return rules["fallback"]


def wanted():
    with open(RULES) as f:
        rules = json.load(f)
    _serial, monitors, logical, _props = display_state()
    builtin = {m[0]: bool(m[2].get("is-builtin", False)) for m in monitors}
    per_monitor = []
    for lm in logical:
        spec = lm[5][0]
        per_monitor.append(layout_for(rules, spec, builtin.get(spec, False)))
    workspaces = max(1, len(settings.get_value("selected-layouts")))
    return [list(per_monitor) for _ in range(workspaces)]


def reconcile(dry_run=False):
    value = wanted()
    if dry_run:
        print(json.dumps(value))
        return
    if value != settings.get_value("selected-layouts").unpack():
        settings.set_value("selected-layouts", GLib.Variant("aas", value))


def in_window():
    return GLib.get_monotonic_time() < window_end


def on_monitors_changed(*_args):
    global window_end
    window_end = GLib.get_monotonic_time() + WINDOW_US
    reconcile()


def on_selected_changed(*_args):
    if in_window():
        reconcile()


def main():
    if "--dry-run" in sys.argv:
        reconcile(dry_run=True)
        return
    reconcile()
    bus.signal_subscribe(
        "org.gnome.Mutter.DisplayConfig",
        "org.gnome.Mutter.DisplayConfig",
        "MonitorsChanged",
        "/org/gnome/Mutter/DisplayConfig",
        None,
        Gio.DBusSignalFlags.NONE,
        on_monitors_changed,
    )
    settings.connect("changed::selected-layouts", on_selected_changed)
    GLib.MainLoop().run()


main()
