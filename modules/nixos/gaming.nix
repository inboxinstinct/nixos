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
    # Native Path of Building / Path of Building 2 (PoE build planner). Unstable: it downloads
    # PoB's latest Lua code at startup, and 0.3.x added the gzip inflate/deflate and LuaJIT
    # script-header fixes that current PoB code needs (stable is 0.2.18).
    unstable.rusty-path-of-building
  ];
}
