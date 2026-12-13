{ pkgs, ... }:

{
  programs.steam = {
    enable = true;
    # protontricks-launch runs Windows companion tools (e.g. CaptureAge for AoE2) inside a
    # game's own Proton prefix, so they share its wineserver and can see the running game.
    protontricks.enable = true;
  };
  programs.gamemode.enable = true;
  services.lact.enable = true; # AMD GPU fan curves / monitoring
  # Game clips (home/adam/clips.nix). The module's setcap'd gsr-kms-server lets it capture
  # the screen straight from KMS, with no portal prompt and less overhead than the portal.
  programs.gpu-screen-recorder.enable = true;

  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt
    wine-latest # Wine dev release built from source (overlays/default.nix); WoW64, runs 32-bit apps too
    unstable.winetricks
  ];
}
