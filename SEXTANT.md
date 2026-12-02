# Branch `sextant`: deze repo als Sextant fleet-repository

`main` blijft de oude opzet met `install.sh`. Deze branch is dezelfde config,
omgebouwd naar het formaat van een Sextant-overlay.

| Was                          | Is nu                                              |
|------------------------------|----------------------------------------------------|
| `hosts/laptop-*.nix`         | `hardware/laptop-*.nix` (hardware profiles)        |
| `org/` (via flake)           | overlay `werkplek-org`, op org-niveau in fleet.json |
| `Partners/Edwin`, `Ruud`     | overlays `partner-edwin` / `partner-ruud`, op groepen `edwin` / `ruud` |
| 4 vaste nixosConfigurations  | één host per ingespoeld device (console schrijft `devices` in fleet.json) |
| `Config-system-hostname.nix` | weg: Sextant geeft de naam (device-tag)            |
| `dawo.autoUpdate` + repoUrl  | weg: Sextant regelt comin en de rollout-rings      |
| `install.sh` / `installer/`  | niet meer gebruikt: Sextant bouwt de USB (Add a laptop) |

DAWO-Core is opgehoogd van v0.2.0 naar 0.3.0 (rev 78c6c7b), de versie die
Sextant nodig heeft.

## Eerst doen (op een machine met nix en toegang tot Codeberg)

    nix flake lock
    nix eval .#catalog --json > catalog.json
    nix eval .#nixosConfigurations --apply builtins.attrNames   # leeg tot er devices zijn

Commit `flake.lock` en `catalog.json`.

## Nog na te lopen

- Opties uit DAWO-Core 0.2.0 die in `org/default.nix` staan (`dawo.desktop.plasma.enable`,
  `dawo.pam.lockout.services`, `dawo.secureboot.enable`) moeten in 0.3.0 nog bestaan.
- De SATA-schijf-override in `hardware/laptop-sata.nix` (zie het commentaar daar).
- `pam_allow_groups` bij Edwin bevat nog een placeholder.
