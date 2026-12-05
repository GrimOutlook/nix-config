{ config, lib, ... }:
{
  host.home-manager.config.wayland.windowManager.hyprland.settings.monitor =
    lib.mkIf config.host.hyprland.enable
      [
        "DP-3, 2560x1440@239.99, 0x0, 1"
        "DP-2, 2560x1440@239.99, 2560x-1120, 1, transform, 3"
        "DP-1, 2560x1440@239.99, 0x-1440, 1"
      ];

  host.niri.extraConfig = lib.mkIf config.host.niri.enable ''
    output "DP-3" {
        mode "2560x1440@239.992"
        position x=0 y=0
        scale 1
    }
    output "DP-2" {
        mode "2560x1440@239.992"
        position x=2560 y=-1120
        transform "270"
        scale 1
    }
    output "DP-1" {
        mode "2560x1440@239.992"
        position x=0 y=-1440
        scale 1
    }
  '';

  host.display-manager.extraConfig = ''
    output DP-3 mode 2560x1440@239.99Hz position 0 0 scale 1
    output DP-2 mode 2560x1440@239.99Hz position 2560 -1120 scale 1 transform 270
    output DP-1 mode 2560x1440@239.99Hz position 0 -1440 scale 1
  '';
}
