# Look of the Discover voice overlay (installed in modules/nixos/apps.nix): a translucent
# dark HUD in the style of macOS, with round avatars, Inter, and the system green/red.
#
# Discover keeps its settings and Discord's access token in one file,
# ~/.config/discover_overlay/config.ini, and rewrites it, so Home Manager can't own it.
# Instead each switch merges these keys into it and leaves the rest (the token) alone.
# Discover watches the file and restyles live. Edits to these keys in its settings
# window last until the next switch.
{ lib, pkgs, ... }:

let
  rgba =
    r: g: b: a:
    builtins.toJSON [
      r
      g
      b
      a
    ];
  hud = alpha: rgba 0.11 0.11 0.12 alpha; # macOS dark-mode window grey
  style = pkgs.writeText "discover-style.ini" (
    lib.generators.toINI { } {
      main = {
        font = "Inter SemiBold 10";
        fg_col = rgba 1.0 1.0 1.0 0.9; # name
        fg_hi_col = rgba 1.0 1.0 1.0 1.0; # name while talking
        bg_col = hud 0.42; # name background
        hi_col = hud 0.7; # name background while talking
        mt_bg_col = hud 0.42;
        tk_col = rgba 0.19 0.82 0.35 1.0; # talking ring: macOS systemGreen
        mt_col = rgba 1.0 0.27 0.23 1.0; # mute icon: macOS systemRed
        bo_col = rgba 0.0 0.0 0.0 0.0;
        avatar_bg_col = rgba 0.0 0.0 0.0 0.0;
        square_avatar = false;
        icon_transparency = 0.75; # avatar opacity, despite the name (1.0 = opaque)
        fancy_border = true;
        border_width = 2;
        avatar_size = 32;
        icon_spacing = 6;
        text_padding = 8;
        nick_length = 24;
        # Float clear of the screen edge, like a macOS HUD.
        vert_edge_padding = 16;
        horz_edge_padding = 16;
      };
    }
  );
in
{
  home.activation.discoverStyle = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.config/discover_overlay"
    run touch "$HOME/.config/discover_overlay/config.ini"
    run ${pkgs.crudini}/bin/crudini --merge "$HOME/.config/discover_overlay/config.ini" < ${style}
  '';
}
