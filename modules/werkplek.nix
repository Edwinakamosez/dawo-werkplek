# Werkplek: alleen wat DAWO-Core 0.3.0 zelf niet biedt.
#
#   - EuroOffice           (Core kent alleen libreoffice/collabora)
#   - Entra ID-login       (Core's identity is SSSD/LDAP; dit is Himmelblau,
#                           met GDM i.p.v. SDDM voor MFA)
#   - achtergrond          (per partner = per groep)
#   - Nextcloud-server     (per partner = per groep)
#
# Alles met description en label verschijnt in de Sextant-console als
# instelling, per org, groep of device. Eigen namespace (dawo.werkplek), zodat
# niets botst met opties van DAWO-Core.
{ config, lib, pkgs, inputs, himmelblau, ... }:
let
  cfg = config.dawo.werkplek;

  # Achtergronden die in assets/wallpapers staan. "dawo" = DAWO-standaard.
  wallpapers = {
    debruinonline = ../assets/wallpapers/debruinonline.png;
    dawo-black = ../assets/wallpapers/dawo-black.png;
    dawo-dark = ../assets/wallpapers/dawo-dark.png;
  };

  # EuroOffice zit nog niet in nixpkgs 26.05: uit de unstable-input van DAWO.
  unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};

  wallpaperImage = "${wallpapers.${cfg.wallpaper}}";
  # DAWO maakt bureaubladen 1 t/m 5 aan (één per scherm).
  desktops = builtins.listToAttrs (map
    (n: {
      name = toString n;
      value.Wallpaper."org.kde.image".General.Image = lib.mkForce wallpaperImage;
    }) [ 1 2 3 4 5 ]);
in
{
  imports = [ himmelblau.nixosModules.himmelblau ];

  options.dawo.werkplek = {
    apps.euroOffice = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "EuroOffice desktop editors (uit nixpkgs-unstable).";
    } // { label = "EuroOffice"; };

    apps.nextcloud = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Nextcloud-synchronisatieclient.";
    } // { label = "Nextcloud-client"; };

    nextcloud.serverUrl = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Nextcloud-server die de client vooraf ingevuld krijgt (login via de browser). Leeg = de gebruiker vult hem zelf in.";
    } // { label = "Nextcloud-server"; };

    entra.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Inloggen met Entra ID (Himmelblau). Vul per groep ook het domein en de app-ID in.";
    } // { riskClass = "high"; label = "Entra ID-login"; };

    entra.domain = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Entra-domein van de gebruikers, bijvoorbeeld debruinonline.net.";
    } // { label = "Entra-domein"; };

    entra.appId = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Application (client) ID van de app registration voor Himmelblau.";
    } // { label = "Entra app-ID"; };

    entra.allowGroups = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Object-ID's van Entra-groepen die mogen inloggen. Leeg = iedereen uit het domein.";
    } // { riskClass = "high"; label = "Entra-groepen met toegang"; };

    wallpaper = lib.mkOption {
      type = lib.types.enum ([ "dawo" ] ++ builtins.attrNames wallpapers);
      default = "dawo";
      description = "Achtergrond voor bureaublad en vergrendelscherm (Plasma). dawo = DAWO-standaard.";
    } // { label = "Achtergrond"; };
  };

  config = lib.mkMerge [
    {
      environment.systemPackages =
        lib.optional cfg.apps.euroOffice unstable.euro-office-desktopeditors
        ++ lib.optional cfg.apps.nextcloud pkgs.nextcloud-client;
    }

    (lib.mkIf (cfg.apps.nextcloud && cfg.nextcloud.serverUrl != "") {
      environment.etc."Nextcloud/nextcloud.cfg".text = ''
        [General]
        overrideServerUrl=${cfg.nextcloud.serverUrl}
        forceLoginV2=true
      '';
    })

    (lib.mkIf cfg.entra.enable {
      assertions = [{
        assertion = cfg.entra.domain != "" && cfg.entra.appId != "";
        message = "dawo.werkplek.entra: domein en app-ID moeten ingevuld zijn (groepsinstelling in de console).";
      }];
      services.himmelblau.enable = true;

      # SDDM ondersteunt geen MFA, GDM wel. Plasma blijft de sessie.
      services.displayManager.sddm.enable = lib.mkForce false;
      services.displayManager.gdm.enable = lib.mkForce true;
      services.displayManager.defaultSession = lib.mkDefault "plasma";
      # Geen gebruikerslijst op het inlogscherm: Entra-gebruikers typen hun UPN.
      programs.dconf.profiles.gdm.databases = [
        { settings."org/gnome/login-screen".disable-user-list = true; }
      ];

      # Standaardlijst van Himmelblau + "kde" (KDE-vergrendelscherm).
      services.himmelblau.pamServices = [ "passwd" "login" "su" "systemd-user" "kde" ];
      services.himmelblau.settings = {
        domain = [ cfg.entra.domain ];
        app_id = cfg.entra.appId;
        shell = "/run/current-system/sw/bin/bash";
      } // lib.optionalAttrs (cfg.entra.allowGroups != [ ]) {
        pam_allow_groups = cfg.entra.allowGroups;
      };
    })

    # DAWO zet zijn achtergrond via nix-maid voor alle gebruikers; wij
    # overschrijven precies die waarden.
    (lib.mkIf (cfg.wallpaper != "dawo" && config.dawo.desktop.plasma.enable) {
      maid.sharedModules = [{
        kconfig.settings = {
          "plasma-org.kde.plasma.desktop-appletsrc".Containments = desktops;
          kscreenlockerrc.Greeter.Wallpaper."org.kde.image".General.Image = lib.mkForce wallpaperImage;
          plasmarc.Wallpapers.usersWallpapers = lib.mkForce wallpaperImage;
        };
      }];
    })
  ];
}
