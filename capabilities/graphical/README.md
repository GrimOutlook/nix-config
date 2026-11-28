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
