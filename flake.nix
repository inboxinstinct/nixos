{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";  # match your nixos-version, or nixos-unstable
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Secure Boot for NixOS (see TODO.md). Pinned to a release tag.
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-desktop-nix-flake = {
      url = "github:poeck/claude-desktop-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Codex/ChatGPT desktop: wraps OpenAI's official Linux .deb, pinned by hash
    codex-desktop-linux = {
      url = "github:ilysenko/codex-desktop-linux";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, lanzaboote, claude-desktop-nix-flake, codex-desktop-linux, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";   # aarch64-linux on ARM
      modules = [
        ./configuration.nix
        claude-desktop-nix-flake.nixosModules.default
        codex-desktop-linux.nixosModules.default
        home-manager.nixosModules.home-manager
        lanzaboote.nixosModules.lanzaboote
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
