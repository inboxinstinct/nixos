{ pkgs, ... }:

{
  programs.steam.enable = true;
  programs.gamemode.enable = true;
  services.lact.enable = true; # AMD GPU fan curves / monitoring

  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt
    wine-latest # Wine dev release built from source (overlays/default.nix); WoW64, runs 32-bit apps too
    unstable.winetricks
  ];
}
