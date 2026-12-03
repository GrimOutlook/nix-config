# Graphical Capabilities

Handles configuration for systems that need a display manager, audio, etc.

## Firefox upload workaround

Firefox disables HTTP/3 (QUIC/UDP) by default: a YouTube upload running at
around 1 MB/s on a gigabit uplink became much faster when HTTP/3 was disabled.
This is a workaround, not a confirmed diagnosis of the browser, router, ISP,
or Google endpoint. It affects all Firefox sites, not just YouTube.

Hosts can opt out and re-enable HTTP/3 with:

```nix
host.firefox.disableHttp3 = false;
```

The preference is managed by a locked Firefox policy; rebuild and restart
Firefox for changes to take effect. Re-test the same upload with HTTP/3 on and
off after browser/network updates to determine whether the workaround is still
needed.

## Idle power management

Graphical hosts enable `host.idle` by default (Niri or Hyprland required).
After **5 minutes** without input, swayidle locks with swaylock and then turns
monitors off. After **30 minutes**, it suspends the host. Activity turns monitors
back on, and the session is also locked before sleep initiated by other means.
The lock command waits until the compositor has acquired the lock before
turning displays off. Timers are seconds since the last input, not cumulative.

## Login screen: SDDM + Thyx

Graphical hosts use SDDM with the pinned Thyx theme. Its Wayland greeter runs
inside Sway, which supports the idle-notification protocol and output-power
commands required by swayidle. This replaces Noctalia Greeter, whose compositor
could blank displays but did not provide the idle integration needed to suspend.
Noctalia remains the desktop shell.

The greeter starts its own swayidle process inside Sway, using the same
`host.idle.displayOffAfter` and `suspendAfter` timers as the desktop. No lock
command is needed at the login screen. Activity restores display power. The
greeter idle client is tied to its Wayland connection, not a lingering user
service. A narrow polkit rule permits the active local `sddm` user to suspend,
including with other sessions present, but never to ignore sleep inhibitors.
SSH activity does not reset Wayland idle timers; inhibit sleep for remote work.

Greeter-only Sway output/input settings go in
`host.display-manager.extraConfig`; Berlin's three-output geometry is included.
The desktop compositor remains Niri (or Hyprland when selected). NixOS also
registers a Sway session as a consequence of enabling its normal seat setup.
Berlin passed a live login-screen suspend/WoL test using the full 30-minute
timeout: the kernel suspend-success counter increased, the boot ID remained
unchanged, and WoL restored SSH. Display blanking and login handoff still need
independent live verification.

Override the defaults per host:

```nix
host.idle = {
  lockAfter = 300;
  displayOffAfter = 300;
  suspendAfter = 1800; # null disables automatic suspend
};
# Or disable the entire policy:
# host.idle.enable = false;
```

Each timer accepts `null` to disable it independently. Equal lock/display timers
use one command, locking before display-off. Separate timers can be configured
if desired. Disabling the lock timer does not disable locking before sleep.

Noctalia's native idle manager is disabled on Home Manager activation by
patching only `idle.enabled` in its mutable settings file. Other shell settings
are preserved. Log out and back in after first deployment so an already-running
Noctalia instance cannot retain the old idle policy; do not re-enable its idle
manager while swayidle is enabled. Disabling `host.idle` does not automatically
re-enable Noctalia's idle manager.

Input inactivity does not imply the machine is doing no work. Use a sleep
inhibitor for long-running work, for example:
`systemd-inhibit --what=sleep --mode=block --why="Long build" nix build ...`.
Wake-on-LAN from suspend should be tested separately from wake from shutdown.

## Niri / Look test configuration

On the `test/niri-look` branch, `host.graphical.enable` defaults to Niri with
Look as the launcher. Noctalia still provides the bar, notifications, and
wallpaper. The greeter selects the Niri session; Berlin retains its three-output
layout. Look is pinned through its upstream flake and uses its binary cache.

Keybindings retain Super as the main modifier:

- Super+Space or Alt+Space: toggle Look.
- Super+T / Super+E: terminal / file manager.
- Super+H/J/K/L: focus columns/windows; add Shift to move them.
- Super+1–0: focus workspace; Super+Alt+1–0 moves a window there.
- Super+F: float; Super+Shift+F: fullscreen; Super+Tab: tabbed column.
- Super+R: cycle column width; Super+Shift+E: exit Niri.
- Print: native interactive capture (clipboard and screenshot directory).
- Super+Print: annotate the current clipboard image with Satty after capture.

Niri does not implement the screencopy protocol used by the existing grim/slurp
scripts, so screenshot bindings use native capture instead. Hyprland-specific
hy3 groups and scratchpad bindings have no direct translation in this test.

Host-specific output KDL goes in `host.niri.extraConfig`; extra keybindings go
in `host.niri.extraBinds`. Evaluate/build locally from the wrapper with
`just eval-host HOST` / `just build-host HOST` to use this unpublished branch.
