{
  config,
  lib,
  ...
}:
let
  cfg = config.host.firefox;

  bitwardenExtensionId = "{446900e4-71c2-419f-a6a7-df9c091e268b}";

  ownerUser = config.host.owner.username;
  ownerGroup = config.users.users.${ownerUser}.group;
  ownerHome = config.users.users.${ownerUser}.home;
  managedStorageDir = "${ownerHome}/.mozilla/managed-storage";
in
{
  options.host.firefox = {
    enable = lib.mkEnableOption "Enable Firefox";

    disableHttp3 = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Disable HTTP/3 (QUIC/UDP) in Firefox to work around slow uploads.
        Set to false on systems that should use HTTP/3 instead.
      '';
    };

    # Opt-in: the private site supplies the ciphertext and must ensure that
    # the host is an encryption recipient before enabling this integration.
    bitwardenManagedEnvironment =
      lib.mkEnableOption ''
        seeding the Bitwarden extension with the self-hosted Vaultwarden
        server URL, from an agenix secret
      ''
      // {
        default = false;
      };
    bitwardenSecretFile = lib.mkOption {
      type = lib.types.path;
      description = "Encrypted Bitwarden managed-storage manifest supplied by the private site.";
    };
  };

  config = lib.mkIf cfg.enable {
    host.nix.realtimePackages = [ "firefox" ];

    programs.firefox = {
      enable = true;

      policies = {
        # Performance and security basics
        AppAutoUpdate = false;
        HardwareAcceleration = true;
        CaptivePortal = false;

        # Privacy: Disable telemetry and data collection
        DisableFeedbackCommands = true;
        DisableFirefoxStudies = true;
        DisablePocket = true;
        DisableTelemetry = true;
        DisableFirefoxAccounts = false;

        # Autofill and form history: Bitwarden (see ExtensionSettings below) is
        # the password manager, so Firefox's own login store only duplicates it
        # -- and nothing else should be silently refilling addresses, cards or
        # past form entries. `Preferences` below locks the individual
        # formautofill/signon prefs that these two policies do not cover.
        DisableFormHistory = true;
        OfferToSaveLogins = false;

        # UI and Behavior customization
        DontCheckDefaultBrowser = true;
        DisableSetDesktopBackground = true;
        Certificates.EnterpriseRoots = true;
        MicrosoftEntraSSO = true;
        WindowsSSO = true;

        # Clean up the "New Tab" page
        FirefoxHome = {
          Search = false;
          TopSites = false;
          SponsoredTopSites = false;
          Highlights = false;
          Pocket = false;
          SponsoredPocket = false;
          Snippets = false;
        };

        # Disable onboarding and recommendations
        UserMessaging = {
          ExtensionRecommendations = false;
          SkipOnboarding = true;
        };

        # Declaratively installed add-ons. Firefox fetches each XPI from AMO on
        # first run (so versions are not pinned by the flake); everything not
        # listed here is blocked from installing.
        ExtensionSettings = {
          "*".installation_mode = "blocked";

          "uBlock0@raymondhill.net" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
            installation_mode = "force_installed";
          };

          "addon@darkreader.org" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/darkreader/latest.xpi";
            installation_mode = "force_installed";
          };

          ${bitwardenExtensionId} = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/bitwarden-password-manager/latest.xpi";
            installation_mode = "force_installed";
          };

          # Overlaps with the native `privacy.query_stripping` prefs below;
          # ClearURLs covers more rules but does so by injecting into pages.
          "{74145f27-f039-47ce-a470-a662b129930a}" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/clearurls/latest.xpi";
            installation_mode = "force_installed";
          };

          "firefox-extension@steamdb.info" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/steam-database/latest.xpi";
            installation_mode = "force_installed";
          };

          "{6b733b82-9261-47ee-a595-2dda294a4d08}" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/yomitan/latest.xpi";
            installation_mode = "force_installed";
          };

          "sponsorBlocker@ajay.app" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/sponsorblock/latest.xpi";
            installation_mode = "force_installed";
          };
        };

        DisableAppUpdate = true;
        OverrideFirstRunPage = "";
        PictureInPicture.Enabled = false;
        PromptForDownloadLocation = false;

        # Low-level preference overrides
        Preferences = {
          # YouTube uploads over HTTP/3 were around 1 MB/s on a gigabit
          # uplink; retrying with HTTP/3 disabled made uploads much faster.
          # The underlying browser/network/endpoint cause is not isolated.
          # Default to TCP-based HTTP, but allow hosts to opt out via
          # host.firefox.disableHttp3 = false. Revisit after browser/network
          # updates by comparing the same upload with HTTP/3 on and off.
          "network.http.http3.enable" = {
            Value = !cfg.disableHttp3;
            Status = "locked";
          };

          "widget.use-xdg-desktop-portal.file-picker" = 1; # Use system file picker
          "browser.tabs.loadInBackground" = true;
          "media.ffmpeg.vaapi.enabled" = true; # Enable hardware video acceleration
          "browser.aboutConfig.showWarning" = false;
          "browser.warnOnQuitShortcut" = true;
          # Strip the common tracking params (utm_*, fbclid, gclid, ...)
          # natively, so the cheap cases never need a content script.
          # ClearURLs (see ExtensionSettings above) handles the long tail.
          "privacy.query_stripping.enabled" = true;
          "privacy.query_stripping.enabled.pbmode" = true;
          # Address/credit-card autofill, its field-detection heuristics, and
          # automatic login filling -- all off (see DisableFormHistory above).
          "extensions.formautofill.addresses.enabled" = false;
          "extensions.formautofill.creditCards.enabled" = false;
          "extensions.formautofill.heuristics.enabled" = false;
          "signon.autofillForms" = false;
        };

        PopupBlocking = {
          Default = false;
          Locked = true;
        };

        # Privacy: Disable address bar suggestions
        FirefoxSuggest = {
          WebSuggestions = false;
          SponsoredSuggestions = false;
          ImproveSuggest = false;
          Locked = true;
        };
      };
    };

    # Point the Bitwarden extension at the self-hosted Vaultwarden instance.
    #
    # This deliberately does NOT go through `programs.firefox.policies`. The
    # policy route (`3rdparty.Extensions.<id>`) would work, but policies.json
    # is rendered at eval time into the world-readable Nix store, so the URL
    # would end up in this public repo. Instead the whole WebExtension
    # managed-storage manifest is the secret, decrypted at activation.
    #
    # Firefox searches exactly two directories for native manifests
    # (`NativeManifests.sys.mjs`): the per-user one, `~/.mozilla/`, and a
    # system one. On stock Linux the system one is `/usr/lib/mozilla/`, but
    # nixpkgs' wrapper repoints it at `<firefox>/lib/mozilla/` -- inside the
    # store, so nothing can be dropped there, and a manifest under
    # `/usr/lib/mozilla/` is never read. Confirmed by strace: Firefox opens
    # only `~/.mozilla/managed-storage/<id>.json` and
    # `/nix/store/...-firefox-<v>/lib/mozilla/managed-storage/<id>.json`.
    # Hence the per-user path, named after the extension ID.
    #
    # Bitwarden reads `environment.base` out of `browser.storage.managed` and
    # calls `setUrlsToManagedEnvironment()` -- but only from its
    # `runtime.onInstalled` handler, gated on its own `extensionInstalled`
    # flag. It is a one-shot at first install: a profile that already has the
    # add-on will NOT pick up a manifest added later; the extension has to be
    # reinstalled (or the profile recreated). It seeds the URL only; email,
    # master password and 2FA stay manual.
    systemd.tmpfiles.rules = lib.mkIf cfg.bitwardenManagedEnvironment [
      "d ${ownerHome}/.mozilla 0755 ${ownerUser} ${ownerGroup} -"
      "d ${managedStorageDir} 0755 ${ownerUser} ${ownerGroup} -"
    ];

    age.secrets = lib.mkIf cfg.bitwardenManagedEnvironment {
      firefox-bitwarden-managed-storage = {
        file = cfg.bitwardenSecretFile;
        path = "${managedStorageDir}/${bitwardenExtensionId}.json";
        owner = ownerUser;
        group = ownerGroup;
        mode = "0400";
      };
    };

    # Enable Geoclue2 and permit Firefox to access location information.
    services.geoclue2 = {
      enable = lib.mkDefault true;
      appConfig.firefox = {
        desktopID = "firefox.desktop";
        isAllowed = true;
      };
    };
  };
}
