{
  description = "Adam's NixOS desktop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # Rolling channel, used only for packages we want newer than the release (pkgs.unstable)
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Declarative KDE Plasma settings (home/adam/plasma). No release tags upstream; locked in flake.lock.
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    # Secure Boot for NixOS. Pinned to a release tag.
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
    # Unofficial Skydive client, pinned to the release reviewed for desktop use.
    freefall = {
      url = "github:colonelpanic8/freefall/v0.12.8";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Bubbles: my iMessage client for the Mac's BlueBubbles Server (github.com/inboxinstinct/bubbles)
    bubbles = {
      url = "github:inboxinstinct/bubbles";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # ActionAV: my clip trimmer and audio mixer. A private repo, so fetched with git over
    # HTTPS, which authenticates through the gh credential helper; `github:` would need a
    # Nix access token.
    actionav = {
      url = "git+https://github.com/inboxinstinct/actionav";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      inherit (self) outputs;
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      overlays = import ./overlays { inherit inputs; };

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs outputs; };
        modules = [ ./hosts/nixos ];
      };

      # `nix fmt`: nixfmt (the official Nix style) over the whole tree
      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);

      # `nix develop` (or direnv): tools for working on this repo
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = with pkgs; [
            nixfmt-tree
            statix
            deadnix
            nixd
          ];
        };
      });

      # `nix flake check`: formatting and lints, plus the system must evaluate and build
      checks = forAllSystems (pkgs: {
        format = pkgs.runCommandLocal "format" { nativeBuildInputs = [ pkgs.nixfmt-tree ]; } ''
          # treefmt writes temp files beside the sources, so check a writable copy
          cp -r --no-preserve=mode ${self} src
          treefmt --ci --tree-root src && touch $out
        '';
        statix = pkgs.runCommandLocal "statix" { nativeBuildInputs = [ pkgs.statix ]; } ''
          statix check --config ${self}/statix.toml ${self} && touch $out
        '';
        deadnix = pkgs.runCommandLocal "deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
          deadnix --fail --exclude ${self}/hosts/*/hardware-configuration.nix -- ${self} && touch $out
        '';
        system = self.nixosConfigurations.nixos.config.system.build.toplevel;
      });
    };
}
