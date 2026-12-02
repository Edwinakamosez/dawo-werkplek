# Instellingen die ALLEEN voor deze laptop gelden.
# Gewone waarden (zonder mkDefault) winnen van org en DAWO.
{ lib, ... }:
{
  # De standaard schijfindeling (Sextant device-module) wijst naar NVMe.
  # Deze laptop heeft een SATA-schijf, dus overschrijven we het pad.
  # CONTROLEREN: dit gaat ervan uit dat die layout de schijf "main" noemt,
  # net als DAWO's disko-single-nvme-luks. Faalt de gate hierop, kijk dan in
  # de device-module van Sextant hoe de schijf daar heet.

  disko.devices.disk.main.device = lib.mkForce "/dev/sda";
}
