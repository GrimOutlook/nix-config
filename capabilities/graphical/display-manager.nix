{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.host.display-manager;
  idle = config.host.idle;
  swaymsg = "${pkgs.sway}/bin/swaymsg";
  idleArgs =
    lib.optionals (idle.displayOffAfter != null) [
      "timeout"
      (toString idle.displayOffAfter)
      "${swaymsg} output '*' power off"
      "resume"
      "${swaymsg} output '*' power on"
    ]
    ++ lib.optionals (idle.suspendAfter != null) [
      "timeout"
      (toString idle.suspendAfter)
      "${pkgs.systemd}/bin/systemctl suspend"
    ];
  swayConfig = pkgs.writeText "sddm-sway.conf" ''
    xwayland disable
    output * bg #111111 solid_color
    input * xkb_layout us
    seat * hide_cursor 5000
    default_border none
    for_window [app_id=".*"] fullscreen enable
    ${lib.optionalString (idle.enable && idleArgs != [ ]) ''
      exec ${pkgs.swayidle}/bin/swayidle -w ${lib.escapeShellArgs idleArgs}
    ''}
    ${cfg.extraConfig}
  '';
in
{
  imports = [ inputs.nix-config.inputs.thyx.nixosModules.default ];

  options.host.display-manager = {
    enable = lib.mkEnableOption "SDDM with Thyx and a Sway greeter compositor";
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Additional Sway configuration for the SDDM greeter only (for example output layout).";
    };
  };

  config = lib.mkIf cfg.enable {
    services.displayManager = {
      defaultSession = lib.mkDefault (if config.host.niri.enable then "niri" else "hyprland");
      sddm = {
        thyx.enable = true;
        wayland = {
          enable = true;
          compositorCommand = "${pkgs.sway}/bin/sway --config ${swayConfig}";
        };
        settings.General.GreeterEnvironment = "QT_WAYLAND_SHELL_INTEGRATION=xdg-shell";
      };
    };

    # Sway needs the normal logind/seat access setup even on Niri desktops.
    programs.sway.enable = true;

    # Permit only the active, local SDDM greeter to request suspend. Desktop
    # sessions retain the normal logind policy; never grant ignore-inhibit.
    security.polkit.extraConfig = lib.mkIf idle.enable ''
      polkit.addRule(function(action, subject) {
        if (subject.user === "sddm" && subject.local && subject.active &&
            (action.id === "org.freedesktop.login1.suspend" ||
             action.id === "org.freedesktop.login1.suspend-multiple-sessions")) {
          return polkit.Result.YES;
        }
      });
    '';
  };
}
