{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";  # match your nixos-version, or nixos-unstable
    # Rolling channel, used only for packages we want newer than 26.05 (see overlay below)
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Declarative KDE Plasma settings (plasma.nix). No release tags upstream; locked in flake.lock.
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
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
    # Bubbles: my iMessage client for the Mac's BlueBubbles Server. Private repo, so git+https
    # (fetched with git's gh credential helper from home.nix) rather than github:, which needs a token.
    bubbles = {
      url = "git+https://github.com/inboxinstinct/bubbles?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, nixpkgs-unstable, home-manager, plasma-manager, lanzaboote, claude-desktop-nix-flake, codex-desktop-linux, bubbles, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";   # aarch64-linux on ARM
      modules = [
        ./configuration.nix
        claude-desktop-nix-flake.nixosModules.default
        codex-desktop-linux.nixosModules.default
        home-manager.nixosModules.home-manager
        lanzaboote.nixosModules.lanzaboote
        {
          # Newer packages from nixos-unstable, without moving the whole system off 26.05
          nixpkgs.overlays = [
            (final: prev:
              # Imported rather than legacyPackages so unfree packages (Discord) evaluate under
              # the system's nixpkgs.config.allowUnfree.
              let unstable = import nixpkgs-unstable {
                inherit (prev.stdenv.hostPlatform) system;
                inherit (prev) config;
              };
              in {
                # Wine dev release, built from source: nixos-unstable's 11.21 package pointed at
                # the official 11.22 tarball (same Gecko 2.47.4 / Mono 11.3.0 add-ons as 11.21).
                # To go back to the prebuilt package: wine-latest = unstable.wineWow64Packages.unstable;
                wine-latest = unstable.wineWow64Packages.unstable.overrideAttrs (old: rec {
                  version = "11.22";
                  name = "wine-wow64-${version}";
                  src = prev.fetchurl {
                    url = "https://dl.winehq.org/wine/source/11.x/wine-${version}.tar.xz";
                    hash = "sha256-8XLpwb5z6GIFferh8OA86VkZmGxd+KGOHAgpw0hjye4=";
                  };
                });
                winetricks-latest = unstable.winetricks;
                # 26.05's Discord 1.0.159 hardcodes libopenh264-2.5.1, but its auto-updated core
                # module downloads 2.7.0, so H.264 streams from others never decode (black screen).
                # 1.0.168 expects 2.7.0 and pins its modules in the store, so they can't drift again.
                discord = unstable.discord;
              })
            (final: prev: { bubbles = bubbles.packages.${prev.stdenv.hostPlatform.system}.default; })
          ];
        }
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.sharedModules = [ plasma-manager.homeModules.plasma-manager ];
          # Existing dotfiles in the way get renamed instead of failing the switch
          home-manager.backupFileExtension = "hm-backup";
          home-manager.users.adam = import ./home.nix;
        }
      ];
    };
  };
}
