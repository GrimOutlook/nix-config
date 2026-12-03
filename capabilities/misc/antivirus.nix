{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.host.antivirus;
in
{
  options.host.antivirus.enable = lib.mkEnableOption "Enable antivirus configurations";

  config = lib.mkIf cfg.enable {
    host.nix.realtimePackages = [ "clamav" ];

    environment.systemPackages = with pkgs; [
      clamav
    ];
    services.clamav = {
      daemon = {
        enable = true;
        settings = {
          OnAccessIncludePath = [ "/home" ];
          OnAccessPrevention = true;
          OnAccessExcludeUname = "clamav";
        };
      };
      # Scheduled scans are opt-in; keep clamd and signature updates enabled.
      scanner.enable = lib.mkDefault false;
      updater.enable = true;
    };
  };
}
