# Nix itself: flakes, store maintenance, rebuild tooling.
{ outputs, pkgs, ... }:

{
  nixpkgs.overlays = builtins.attrValues outputs.overlays;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.optimise.automatic = true; # dedupe the store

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
