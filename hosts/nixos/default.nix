# This machine: AMD desktop (ASUS ROG Strix B650E-F, RX 7900 XT), dual-boots Windows on
# another NVMe disk. Only hardware- and machine-specific settings live here; everything
# else is a feature module from ../../modules/nixos.
{ inputs, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    inputs.lanzaboote.nixosModules.lanzaboote
    ../../modules/nixos
  ];

  # EFI boot loader: Lanzaboote (a Secure Boot-signing systemd-boot), configured below.
  boot.loader.efi.canTouchEfiVariables = true;
  # Keep /boot from filling up with old generations (Lanzaboote reuses this limit)
  boot.loader.systemd-boot.configurationLimit = 10;

  # Secure Boot via Lanzaboote (see TODO.md). It replaces the systemd-boot module with a
  # signing version of it, so systemd-boot itself stays off. Keys live in pkiBundle and
  # must exist BEFORE the first rebuild: `sudo sbctl create-keys`.
  boot.loader.systemd-boot.enable = false;
  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };
  environment.systemPackages = [ pkgs.sbctl ]; # Secure Boot key management

  # Latest kernel: newer amdgpu fixes for RDNA3 (RX 7900) GPU hangs and queue resets.
  # On 6.18 LTS, CS2 hung the GPU and the per-queue reset failed (2026-12-01).
  # If a new kernel misbehaves, pick an older generation in the boot menu.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # ROCm OpenCL ICD for the RX 7900. DaVinci Resolve has no GPU path on Linux without
  # OpenCL (or CUDA), and refuses to start with "Unsupported GPU Processing Mode".
  hardware.amdgpu.opencl.enable = true;

  # Tailscale MagicDNS and `ssh adam@nixos` depend on this name.
  networking.hostName = "nixos";
  # Wake from sleep/off with a magic packet (Moonlight's "Wake PC" on the Mac). LAN only: the
  # broadcast doesn't cross Tailscale. Applied via a systemd .link file, which NetworkManager leaves alone.
  networking.interfaces.eno1.wakeOnLan.enable = true;

  # First NixOS release installed on this machine. Never change it: it is not the
  # NixOS version, it pins stateful defaults (https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion).
  system.stateVersion = "26.05";
}
