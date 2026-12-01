{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";  # match your nixos-version, or nixos-unstable
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-desktop-nix-flake = {
      url = "github:poeck/claude-desktop-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, claude-desktop-nix-flake, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";   # aarch64-linux on ARM
      modules = [
        ./configuration.nix
        claude-desktop-nix-flake.nixosModules.default
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          # Existing dotfiles in the way get renamed instead of failing the switch
          home-manager.backupFileExtension = "hm-backup";
          home-manager.users.adam = import ./home.nix;
        }
      ];
    };
  };
}
