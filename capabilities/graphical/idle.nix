{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.host.idle;
  configHostNoctaliaEnabled = config.host.noctalia.enable;
  timeoutOption =
    default: description:
    lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      inherit default description;
    };
  lock = "${pkgs.swaylock}/bin/swaylock --daemonize";
  monitors =
    state:
    if config.host.niri.enable then
      "${pkgs.niri}/bin/niri msg action power-${state}-monitors"
    else
      "${pkgs.hyprland}/bin/hyprctl dispatch dpms ${state}";
in
{
  options.host.idle = {
    enable = lib.mkEnableOption "session locking, display power saving and idle suspend";
    lockAfter = timeoutOption 300 "Input inactivity in seconds before locking; null disables the timer.";
    displayOffAfter = timeoutOption 300 "Input inactivity in seconds before turning displays off; null disables the timer.";
    suspendAfter = timeoutOption 1800 "Input inactivity in seconds before suspend; null disables the timer.";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.host.niri.enable || config.host.hyprland.enable;
        message = "host.idle requires Niri or Hyprland.";
      }
    ];

    # The SDDM greeter runs its own swayidle instance; see display-manager.nix.

    # PAM is required for swaylock to authenticate an unlock attempt.
    security.pam.services.swaylock = { };

    host.home-manager.config = { config, lib, ... }: {
      programs.swaylock.enable = true;
      services.swayidle = {
        enable = true;
        # -w waits for swaylock to daemonize only after acquiring the session lock.
        extraArgs = [ "-w" ];
        events = {
          before-sleep = lock;
          lock = lock;
          after-resume = monitors "on";
        };
        timeouts =
          lib.optional (cfg.lockAfter != null) {
            timeout = cfg.lockAfter;
            command = lock + lib.optionalString (cfg.displayOffAfter == cfg.lockAfter) " && ${monitors "off"}";
            resumeCommand = if cfg.displayOffAfter == cfg.lockAfter then monitors "on" else null;
          }
          ++ lib.optional (cfg.displayOffAfter != null && cfg.displayOffAfter != cfg.lockAfter) {
            timeout = cfg.displayOffAfter;
            command = monitors "off";
            resumeCommand = monitors "on";
          }
          ++ lib.optional (cfg.suspendAfter != null) {
            timeout = cfg.suspendAfter;
            command = "${pkgs.systemd}/bin/systemctl suspend";
          };
      };

      # Noctalia's settings are mutable and only seeded once. Patch this single
      # key on every activation, preserving the user's other shell settings.
      home.activation.disableNoctaliaIdle = lib.mkIf configHostNoctaliaEnabled (
        lib.hm.dag.entryAfter [ "noctaliaSettings" ] ''
                    settings=${lib.escapeShellArg "${config.xdg.configHome}/noctalia/settings.json"}
                    if [ -f "$settings" ]; then
                      run ${pkgs.python3}/bin/python3 - "$settings" <<'PY'
          import json
          import os
          import sys
          import tempfile

          path = sys.argv[1]
          with open(path) as source:
              settings = json.load(source)
          settings.setdefault("idle", {})["enabled"] = False
          fd, temporary = tempfile.mkstemp(dir=os.path.dirname(path))
          try:
              with os.fdopen(fd, "w") as output:
                  json.dump(settings, output, indent=2)
                  output.write("\n")
              os.replace(temporary, path)
          finally:
              if os.path.exists(temporary):
                  os.unlink(temporary)
          PY
                    fi
        ''
      );
    };
  };
}
