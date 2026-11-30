{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";  # match your nixos-version, or nixos-unstable
    claude-desktop-nix-flake.url = "github:poeck/claude-desktop-nix-flake";
  };

  outputs = { nixpkgs, claude-desktop-nix-flake, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";   # aarch64-linux on ARM
      modules = [
        ./configuration.nix
        claude-desktop-nix-flake.nixosModules.default
      ];
    };
  };
}
