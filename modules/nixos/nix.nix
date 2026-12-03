# Nix itself: flakes, store maintenance, rebuild tooling.
{ outputs, pkgs, ... }:

{
  nixpkgs.overlays = builtins.attrValues outputs.overlays;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.optimise.automatic = true; # dedupe the store

  # Flakes only. nixosSystem already pins `nixpkgs` in the registry and NIX_PATH to this
  # flake's input; the installer's root channel was a second, unmanaged nixpkgs.
  nix.channel.enable = false;

  # nh: nicer rebuilds (`nh os switch`) and weekly cleanup of old generations
  programs.nh = {
    enable = true;
    flake = "/home/adam/nixos";
    clean.enable = true;
    clean.extraArgs = "--keep-since 7d --keep 5";
  };

  # Run unpatched dynamically linked binaries (language servers, downloaded tools)
  programs.nix-ld.enable = true;

  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = [ pkgs.nixfmt ];
}
