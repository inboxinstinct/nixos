# Feature modules for the system. Each file owns one concern; hosts import this directory.
{
  imports = [
    ./nix.nix
    ./locale.nix
    ./desktop.nix
    ./audio.nix
    ./networking.nix
    ./sleep.nix
    ./storage.nix
    ./sunshine.nix
    ./keyd.nix
    ./users.nix
    ./home-manager.nix
    ./apps.nix
    ./gaming.nix
    ./poe-key-overlay.nix
    ./bakkesmod.nix
    ./captureage.nix
    ./ollama.nix
    ./computer-use.nix
  ];
}
