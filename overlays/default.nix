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
  };
}
