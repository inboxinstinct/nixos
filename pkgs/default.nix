# Packages that aren't in nixpkgs. Added to pkgs by the `additions` overlay (overlays/default.nix).
pkgs: {
  computer-use-linux = pkgs.callPackage ./computer-use-linux/package.nix { };
  davinci-resolve-mcp = pkgs.callPackage ./davinci-resolve-mcp/package.nix { };
  poe-key-overlay = pkgs.callPackage ./poe-key-overlay/package.nix { };
}
