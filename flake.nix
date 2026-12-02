{
  # DAWO-werkplek als Sextant fleet-repository.
  #
  # Gebaseerd op de starter-overlay van Sextant (internal/starter/overlay).
  # Wat er in de vloot zit (devices, groepen, policies) staat als data in
  # fleet.json en wordt door de console bewerkt. Onze eigen laag-2/4-config
  # bestaat uit twee delen:
  #
  #   modules/werkplek.nix        dawo.werkplek.*-opties (apps, Entra, achtergrond,
  #                               Nextcloud): instellingen in de console
  #   overlays/werkplek-org.nix   vaste org-config (Plasma/GDM, PAM), op org-niveau
  #
  # Het verschil tussen partners is data: groepsinstellingen in fleet.json.
  #
  # Hardware (laag 3) zit in hardwareProfiles hieronder; de console schrijft
  # bij het inspoelen het hardware-veld van een device.
  description = "DAWO-werkplek (Sextant fleet repository)";

  inputs = {
    # DAWO-Core 0.3.0: de Sextant device-module vult dawo.identity, die pas in
    # 0.3.0 bestaat. Zelfde pin als de Sextant-starter.
    dawo.url = "git+https://codeberg.org/DAWO/DAWO-Core.git?rev=78c6c7bfc8aaa1cdbd88fa563da61ec180443484";
    # Sextant main (zoals de starter-overlay): release v0.93.0 heeft nog geen
    # nixosModules.device en geen disko-input. flake.lock pint de commit.
    # (De quickstart-init.sh zoekt deze regel in flake.nix, laten staan:
    #  https://codeberg.org/DAWO/DAWO-Sextant/archive/v0.93.0.tar.gz)
    sextant.url = "git+https://codeberg.org/DAWO/DAWO-Sextant.git";
    sextant.inputs.disko.follows = "dawo/disko";
    dawo.inputs.sextant.follows = "sextant";

    nixpkgs.follows = "dawo/nixpkgs";
    nixpkgs-unstable.follows = "dawo/nixpkgs-unstable";
    nixos-hardware.follows = "dawo/nixos-hardware";
    disko.follows = "dawo/disko";
    home-manager.follows = "dawo/home-manager";
    comin.follows = "dawo/comin";
    nix-flatpak.follows = "dawo/nix-flatpak";
    nix-maid.follows = "dawo/nix-maid";
    lanzaboote.follows = "dawo/lanzaboote";
    agenix.follows = "dawo/agenix";
    deploy-rs.follows = "dawo/deploy-rs";
    rust-overlay.follows = "dawo/rust-overlay";

    # Entra ID-login (gebruikt door modules/werkplek.nix).
    himmelblau.url = "github:himmelblau-idm/himmelblau/main";
  };

  outputs = inputs@{ self, nixpkgs, dawo, sextant, home-manager, himmelblau, ... }:
    let
      system = "x86_64-linux";
      blocks = dawo.modules.nixos;
      fleet = builtins.fromJSON (builtins.readFile ./fleet.json);

      # Wat elk device krijgt.
      baseline = [
        sextant.nixosModules.device
        inputs.agenix.nixosModules.default
      ];

      # Laag 1: DAWO. Zonder disk-layout: die levert de Sextant device-module
      # (die schrijft de installer ook weg).
      workplace = [
        blocks.boot-loader
        blocks.profiles-dawo-generic
        blocks.maid-dawo-generic
        # Onze eigen instellingen (dawo.werkplek.*), zichtbaar in de console.
        ./modules/werkplek.nix
      ];

      classModules = {
        laptop = workplace;
        desktop = workplace;
      };

      coreModulesForClass = context: class:
        assert nixpkgs.lib.assertMsg (classModules ? ${class})
          "${context}: class '${class}' has no image in this fleet repository";
        baseline ++ classModules.${class};
      coreModulesFor = tag:
        coreModulesForClass "device ${tag}" (fleet.devices.${tag}.class or "laptop");
      coreModules = baseline ++ workplace;

      # Laag 3: hardware. laptop-sata/-nvme zijn onze eigen typen; de generic-
      # en vm-profielen gebruikt de console als terugval bij het inspoelen.
      hardwareProfiles = {
        laptop-nvme = { imports = [ blocks.hardware-generic-intel ./hardware/laptop-nvme.nix ]; };
        laptop-sata = { imports = [ blocks.hardware-generic-intel ./hardware/laptop-sata.nix ]; };
        generic-intel = blocks.hardware-generic-intel;
        generic-amd = blocks.hardware-generic-amd;
        vm = { modulesPath, ... }: {
          imports = [
            blocks.hardware-dawo-base
            (modulesPath + "/profiles/qemu-guest.nix")
          ];
        };
      };

      # hostConfig: zoals in de oude flake, nu met de device-tag als naam.
      # himmelblau: voor modules/werkplek.nix (Entra-login).
      specialArgsFor = tag: {
        inherit inputs himmelblau;
        hostConfig = { name = tag; };
      };
      extraModules = [
        ({ ... }: { system.configurationRevision = self.rev or self.dirtyRev or null; })
        home-manager.nixosModules.home-manager
        ({ config, ... }: {
          home-manager.extraSpecialArgs = {
            inherit inputs himmelblau;
            hostConfig = { name = config.sextant.deviceTag; };
          };
        })
      ];

      # catalog.json wordt gegenereerd (nix eval .#catalog --json > catalog.json).
      # Zolang hij er niet is, valt de generator terug op "alles toepassen".
      catalogKeys =
        if builtins.pathExists ./catalog.json
        then map (e: e.name) (builtins.fromJSON (builtins.readFile ./catalog.json))
        else null;
    in
    {
      nixosConfigurations = sextant.lib.generator.mkFleet {
        inherit nixpkgs system fleet coreModules coreModulesFor hardwareProfiles
          catalogKeys specialArgsFor extraModules;
        overlaysDir = ./overlays;
      };

      # De installatie-USB: de console bouwt hem via de gate-runner en biedt
      # hem aan onder "Add a laptop".
      packages.${system}.installer = sextant.lib.mkInstaller { inherit self; };

      catalog =
        let
          exportHostFor = class:
            (sextant.lib.generator.mkFleet {
              inherit nixpkgs system coreModules hardwareProfiles
                specialArgsFor extraModules;
              overlaysDir = ./overlays;
              coreModulesFor = _: coreModulesForClass "catalog export" class;
              fleet = fleet // {
                devices.catalog-export = {
                  inherit class;
                  hardware = "generic-intel";
                  groups = [ ];
                };
              };
            }).catalog-export;
        in
        sextant.lib.exportCatalogFromClassOptions
          (nixpkgs.lib.genAttrs (builtins.attrNames classModules)
            (class: (exportHostFor class).options));
    };
}
