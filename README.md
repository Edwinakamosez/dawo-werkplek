# DAWO-werkplek op Sextant (schone start)

Deze branch is **geen complete repo**. Het zijn alleen de bestanden die we
bovenop de starter-overlay van Sextant zetten
(`DAWO-Sextant/internal/starter/overlay`):

- `flake.nix`: de starter, plus de Himmelblau-input en `modules/werkplek.nix`
- `modules/werkplek.nix`: wat DAWO-Core 0.3.0 zelf niet kan
  (EuroOffice, Entra ID via Himmelblau + GDM, achtergrond, Nextcloud-server)
- `assets/wallpapers/`: de achtergronden

Al het andere komt uit de starter (`fleet.json`, `hardware-profiles.json`) of
wordt opnieuw gegenereerd (`flake.lock`, `catalog.json`).

## In de console instellen

Organisatie:

| Instelling                    | Waarde                                             |
|-------------------------------|----------------------------------------------------|
| `desktop.plasma.enable`       | `true`                                             |
| `pam.lockout.enable`          | `true`                                             |
| `pam.lockout.attempts`        | `5`                                                |
| `pam.lockout.services`        | `login, su, sudo, kde, polkit-1, gdm-password`     |
| `werkplek.apps.euroOffice`    | `true`                                             |
| `werkplek.entra.enable`       | `true`                                             |
| packages                      | `nextcloud-client`                                 |

Groep `edwin`:

| Instelling               | Waarde                                  |
|--------------------------|-----------------------------------------|
| `werkplek.entra.domain`  | `debruinonline.net`                     |
| `werkplek.entra.appId`   | `13f1fd0c-ae85-4a6a-935e-dbb8c5edae2e`  |
| `werkplek.wallpaper`     | `debruinonline`                         |

Groep `ruud`:

| Instelling               | Waarde                                  |
|--------------------------|-----------------------------------------|
| `werkplek.entra.domain`  | `ruudb.it`                              |
| `werkplek.entra.appId`   | `29ad6551-162d-4eec-a100-421e0d6ffed6`  |
| `werkplek.wallpaper`     | `dawo-dark`                             |

Extra apps voor één partner (bijv. KeePassXC): packages op die groep.
