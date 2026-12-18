# Applied to the system's pkgs by modules/nixos/nix.nix, and exported as flake outputs.
{ inputs }:

{
  # pkgs.unstable.<name>: a package from nixos-unstable, without moving the system off the
  # release. Imported rather than legacyPackages so unfree packages (Discord) evaluate
  # under the system's nixpkgs.config.allowUnfree.
  unstable-packages = final: _prev: {
    unstable = import inputs.nixpkgs-unstable {
      inherit (final.stdenv.hostPlatform) system;
      inherit (final) config;
    };
  };

  # Our own packages (pkgs/), as pkgs.<name>
  additions = final: _prev: import ../pkgs final;

  modifications = final: prev: {
    # Wine dev release, built from source: nixos-unstable's 11.21 package pointed at
    # the official 11.22 tarball (same Gecko 2.47.4 / Mono 11.3.0 add-ons as 11.21).
    # To go back to the prebuilt package, use unstable.wineWow64Packages.unstable directly.
    wine-latest = final.unstable.wineWow64Packages.unstable.overrideAttrs (_old: rec {
      version = "11.22";
      name = "wine-wow64-${version}";
      src = prev.fetchurl {
        url = "https://dl.winehq.org/wine/source/11.x/wine-${version}.tar.xz";
        hash = "sha256-8XLpwb5z6GIFferh8OA86VkZmGxd+KGOHAgpw0hjye4=";
      };
    });

    # The claude-desktop flake stopped updating at 2.9939.4, too old for remote sessions to
    # open from the Mac. Same packaging, pointed at the current .deb from Anthropic's apt repo
    # (version and SHA256 from dists/stable/main/binary-amd64/Packages). programs.claude-desktop
    # picks this up as its default package. Drop it once the flake catches up.
    claude-desktop =
      (final.callPackage "${inputs.claude-desktop-nix-flake}/pkgs/claude-desktop" { }).overrideAttrs
        (
          finalAttrs: prevAttrs: {
            version = "18.57950.2";
            src = prev.fetchurl {
              url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${finalAttrs.version}_amd64.deb";
              hash = "sha256-3kJgefRGIEh9FZs2jTEp69a9iNl1bvnc60EEiW27uPQ=";
            };
            # New since 2.x, per the .deb's Depends/Recommends: claude-native links libpipewire,
            # and the sandbox runs bubblewrap, socat and ssh.
            buildInputs = prevAttrs.buildInputs ++ [ final.pipewire ];
            preFixup = prevAttrs.preFixup + ''
              gappsWrapperArgs+=(--suffix PATH : ${
                final.lib.makeBinPath [
                  final.bubblewrap
                  final.socat
                  final.openssh
                ]
              })
            '';
          }
        );
  };
}
