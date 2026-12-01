{ ... }:
{
  programs.firefox.policies.ExtensionSettings."{ac87cfd8-47b1-4401-b32e-f033af5ed96b}" = {
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/get-cookies-txt-locally/latest.xpi";
    installation_mode = "force_installed";
  };
}
