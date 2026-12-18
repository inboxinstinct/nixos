# Packages that aren't in nixpkgs. Added to pkgs by the `additions` overlay (overlays/default.nix).
pkgs: {
  poe-key-overlay = pkgs.callPackage ./poe-key-overlay/package.nix { };
}
