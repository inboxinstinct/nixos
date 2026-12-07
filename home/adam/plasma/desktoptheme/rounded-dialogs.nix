# Rounded, glassier popups for the breeze-clean Plasma style: notification popups, tray
# and calendar popups all draw `dialogs/background`, so they change together.
#
# Generated rather than hand-drawn so the radius is one number. Element names, the
# translucent/opaque/solid variants and the 1px-smaller blur mask follow Breeze's own SVGs
# (libplasma desktoptheme/default); the variant is picked by libplasma's theme_p.cpp
# (translucent when KWin blur is on). `widgets/plasmoidheading` is overridden too: PlasmoidHeading
# hides itself unless it comes from the same theme as `dialogs/background`, and its corners
# have to match the dialog's.
{
  lib,
  linkFarm,
  writeText,
}:

let
  r = 12; # corner radius
  s = 10; # shadow reach outside the window, as Breeze
  m = 6; # content margin; Breeze's 4 lets content touch the larger corners
  l = 32; # length of the stretched edge and centre pieces
  c = s + r; # shadow corner tile
  f = 2 * r + l; # frame block size

  hairline = "0.12"; # ColorScheme-Text edge, the light rim that reads as glass on dark

  str = toString;
  # Float to "0.546": Nix's own float printing warns that it's imprecise.
  fmt =
    x:
    let
      n = builtins.floor (x * 1000 + 0.5);
    in
    "${str (n / 1000)}.${lib.fixedWidthString 3 "0" (str (lib.mod n 1000))}";

  # Place a piece drawn at the origin; mirror it into the other corners and edges.
  place =
    {
      x,
      y,
      w,
      h,
      flipX ? false,
      flipY ? false,
    }:
    "matrix(${if flipX then "-1" else "1"},0,0,${if flipY then "-1" else "1"},${
      str (if flipX then x + w else x)
    },${str (if flipY then y + h else y)})";

  corners = [
    {
      name = "topleft";
      flipX = false;
      flipY = false;
    }
    {
      name = "topright";
      flipX = true;
      flipY = false;
    }
    {
      name = "bottomleft";
      flipX = false;
      flipY = true;
    }
    {
      name = "bottomright";
      flipX = true;
      flipY = true;
    }
  ];

  # Origin of each corner of a 3×3 frame whose corners are `size` and edges `l`.
  cornerPos = size: k: {
    x = if k.flipX then size + l else 0;
    y = if k.flipY then size + l else 0;
  };

  header = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
    <style id="current-color-scheme" type="text/css">
      .ColorScheme-Text { color:#fcfcfc; }
      .ColorScheme-Background { color:#202326; }
      .ColorScheme-Frame { color:#4d4d4d; }
    </style>
  '';

  bg = opacity: ''class="ColorScheme-Background" fill="currentColor" opacity="${opacity}"'';
  rim = ''class="ColorScheme-Text" fill="currentColor" opacity="${hairline}"'';

  # One rounded corner, r×r, drawn as the top-left one. The rim is a filled 1px ring, not a
  # stroke: a stroke widens the element's bounds by half its width, and FrameSvg sizes the
  # borders from those bounds.
  frameCorner = opacity: ''
    <path d="M0,${str r} A${str r},${str r} 0 0 1 ${str r},0 V${str r} Z" ${bg opacity}/>
    <path d="M0,${str r} A${str r},${str r} 0 0 1 ${str r},0 V1 A${str (r - 1)},${str (r - 1)} 0 0 0 1,${str r} Z" ${rim}/>
  '';

  frame =
    {
      opacity,
      ox ? 0,
      oy ? 0,
      prefix ? "",
    }:
    lib.concatMapStrings (k: ''
      <g id="${prefix}${k.name}" transform="${
        place {
          inherit (k) flipX flipY;
          x = ox + (cornerPos r k).x;
          y = oy + (cornerPos r k).y;
          w = r;
          h = r;
        }
      }">
      ${frameCorner opacity}</g>
    '') corners
    + ''
      <g id="${prefix}top"><rect x="${str (ox + r)}" y="${str oy}" width="${str l}" height="${str r}" ${bg opacity}/><rect x="${str (ox + r)}" y="${str oy}" width="${str l}" height="1" ${rim}/></g>
      <g id="${prefix}bottom"><rect x="${str (ox + r)}" y="${str (oy + r + l)}" width="${str l}" height="${str r}" ${bg opacity}/><rect x="${str (ox + r)}" y="${str (oy + f - 1)}" width="${str l}" height="1" ${rim}/></g>
      <g id="${prefix}left"><rect x="${str ox}" y="${str (oy + r)}" width="${str r}" height="${str l}" ${bg opacity}/><rect x="${str ox}" y="${str (oy + r)}" width="1" height="${str l}" ${rim}/></g>
      <g id="${prefix}right"><rect x="${str (ox + r + l)}" y="${str (oy + r)}" width="${str r}" height="${str l}" ${bg opacity}/><rect x="${str (ox + f - 1)}" y="${str (oy + r)}" width="1" height="${str l}" ${rim}/></g>
      <rect id="${prefix}center" x="${str (ox + r)}" y="${str (oy + r)}" width="${str l}" height="${str l}" ${bg opacity}/>
    '';

  # Blur region. Corners are 1px inside the drawn arc: the mask isn't antialiased, so a
  # full-size one shows blurred pixels past the edge (the note in Breeze's SVG). The zero-area
  # moves out to x=0 and y=0 keep each corner's bounds at the full r×r, as Breeze's do.
  masks =
    let
      ox = f + 20;
    in
    lib.concatMapStrings (k: ''
      <path id="mask-${k.name}" transform="${
        place {
          inherit (k) flipX flipY;
          x = ox + (cornerPos r k).x;
          inherit (cornerPos r k) y;
          w = r;
          h = r;
        }
      }" d="M0,${str r} H1 A${str (r - 1)},${str (r - 1)} 0 0 1 ${str r},1 V0 V${str r} Z"/>
    '') corners
    + ''
      <rect id="mask-top" x="${str (ox + r)}" y="0" width="${str l}" height="${str r}"/>
      <rect id="mask-bottom" x="${str (ox + r)}" y="${str (r + l)}" width="${str l}" height="${str r}"/>
      <rect id="mask-left" x="${str ox}" y="${str r}" width="${str r}" height="${str l}"/>
      <rect id="mask-right" x="${str (ox + r + l)}" y="${str r}" width="${str r}" height="${str l}"/>
      <rect id="mask-center" x="${str (ox + r)}" y="${str r}" width="${str l}" height="${str l}"/>
    '';

  # KWin shadow tiles. Each covers `s` outside the window and `r` inside it; the inside part
  # is left empty (but kept in the bounds with a near-invisible rect, as Breeze does) so
  # the shadow doesn't darken the translucent window.
  ramp = [
    {
      o = 0.0;
      a = "0.2";
    }
    {
      o = 0.3333;
      a = "0.1";
    }
    {
      o = 0.5;
      a = "0.05";
    }
    {
      o = 0.5833;
      a = "0.025";
    }
    {
      o = 1.0;
      a = "0";
    }
  ];
  stops =
    from:
    lib.concatMapStrings (
      p: ''<stop offset="${fmt (from + (1.0 - from) * p.o)}" stop-color="#000" stop-opacity="${p.a}"/>''
    ) ramp;
  clear = ''fill="#000" opacity="0.001"'';

  shadows =
    let
      ox = 2 * (f + 20);
    in
    ''
      <defs>
        <radialGradient id="shadow-corner" gradientUnits="userSpaceOnUse" cx="${str c}" cy="${str c}" r="${str c}">${stops (r * 1.0 / c)}</radialGradient>
        <linearGradient id="shadow-edge" gradientUnits="userSpaceOnUse" x1="0" y1="${str s}" x2="0" y2="0">${stops 0.0}</linearGradient>
      </defs>
    ''
    + lib.concatMapStrings (k: ''
      <g id="shadow-${k.name}" transform="${
        place {
          inherit (k) flipX flipY;
          x = ox + (cornerPos c k).x;
          inherit (cornerPos c k) y;
          w = c;
          h = c;
        }
      }">
        <path d="M0,0 H${str c} V${str s} A${str r},${str r} 0 0 0 ${str s},${str c} H0 Z" fill="url(#shadow-corner)"/>
        <rect x="${str s}" y="${str s}" width="${str r}" height="${str r}" ${clear}/>
      </g>
    '') corners
    + ''
      <g id="shadow-top" transform="translate(${str (ox + c)},0)"><rect width="${str l}" height="${str s}" fill="url(#shadow-edge)"/><rect y="${str s}" width="${str l}" height="${str r}" ${clear}/></g>
      <g id="shadow-bottom" transform="matrix(1,0,0,-1,${str (ox + c)},${str (2 * c + l)})"><rect width="${str l}" height="${str s}" fill="url(#shadow-edge)"/><rect y="${str s}" width="${str l}" height="${str r}" ${clear}/></g>
      <g id="shadow-left" transform="matrix(0,1,1,0,${str ox},${str c})"><rect width="${str l}" height="${str s}" fill="url(#shadow-edge)"/><rect y="${str s}" width="${str l}" height="${str r}" ${clear}/></g>
      <g id="shadow-right" transform="matrix(0,1,-1,0,${str (ox + 2 * c + l)},${str c})"><rect width="${str l}" height="${str s}" fill="url(#shadow-edge)"/><rect y="${str s}" width="${str l}" height="${str r}" ${clear}/></g>
      <rect id="shadow-center" x="${str (ox + c)}" y="${str c}" width="${str l}" height="${str l}" ${clear}/>
      <rect id="shadow-hint-top-margin" x="${str ox}" y="${str (2 * c + l + 10)}" width="2" height="${str s}"/>
      <rect id="shadow-hint-bottom-margin" x="${str (ox + 4)}" y="${str (2 * c + l + 10)}" width="2" height="${str s}"/>
      <rect id="shadow-hint-left-margin" x="${str (ox + 8)}" y="${str (2 * c + l + 10)}" width="${str s}" height="2"/>
      <rect id="shadow-hint-right-margin" x="${str (ox + 8)}" y="${str (2 * c + l + 14)}" width="${str s}" height="2"/>
    '';

  marginHints = prefix: size: y: ''
    <rect id="${prefix}hint-top-margin" x="0" y="${str y}" width="2" height="${str size}"/>
    <rect id="${prefix}hint-bottom-margin" x="4" y="${str y}" width="2" height="${str size}"/>
    <rect id="${prefix}hint-left-margin" x="8" y="${str y}" width="${str size}" height="2"/>
    <rect id="${prefix}hint-right-margin" x="8" y="${str (y + 4)}" width="${str size}" height="2"/>
  '';

  dialog =
    {
      opacity,
      shadow ? true,
    }:
    writeText "dialog-background.svg" (
      header
      + frame { inherit opacity; }
      + masks
      + lib.optionalString shadow shadows
      + marginHints "" m (2 * c + l + 30)
      + "</svg>\n"
    );

  # PlasmoidHeading: a header with rounded top corners and a separator below, and a footer
  # with rounded bottom corners and a separator above. Sits on top of the dialog
  # background, so it only adds a tint.
  heading =
    opacity:
    let
      hb = 6; # Breeze's height for the edge that carries the separator
      side =
        prefix: oy: roundTop:
        let
          edgeY = if roundTop then oy + r + l else oy; # separator edge
          sepY = if roundTop then edgeY + hb - 1 else edgeY;
          roundY = if roundTop then oy else oy + hb + l;
          pieces = lib.filter (k: k.flipY == !roundTop) corners;
          square = lib.filter (k: k.flipY == roundTop) corners;
          roundPos = k: {
            x = if k.flipX then r + l else 0;
            y = roundY;
          };
          centerY = if roundTop then oy + r else oy + hb;
        in
        lib.concatMapStrings (k: ''
          <g id="${prefix}-${k.name}" transform="${
            place {
              inherit (k) flipX flipY;
              inherit (roundPos k) x y;
              w = r;
              h = r;
            }
          }">
          ${frameCorner opacity}</g>
        '') pieces
        + lib.concatMapStrings (k: ''
          <g id="${prefix}-${k.name}"><rect x="${
            str (if k.flipX then r + l else 0)
          }" y="${str edgeY}" width="${str r}" height="${str hb}" ${bg opacity}/><rect x="${
            str (if k.flipX then r + l else 0)
          }" y="${str sepY}" width="${str r}" height="1" class="ColorScheme-Frame" fill="currentColor"/></g>
        '') square
        + ''
          <g id="${prefix}-${
            if roundTop then "top" else "bottom"
          }"><rect x="${str r}" y="${str roundY}" width="${str l}" height="${str r}" ${bg opacity}/><rect x="${str r}" y="${
            str (if roundTop then roundY else roundY + r - 1)
          }" width="${str l}" height="1" ${rim}/></g>
          <g id="${prefix}-${
            if roundTop then "bottom" else "top"
          }"><rect x="${str r}" y="${str edgeY}" width="${str l}" height="${str hb}" ${bg opacity}/><rect x="${str r}" y="${str sepY}" width="${str l}" height="1" class="ColorScheme-Frame" fill="currentColor"/></g>
          <g id="${prefix}-left"><rect x="0" y="${str centerY}" width="${str r}" height="${str l}" ${bg opacity}/><rect x="0" y="${str centerY}" width="1" height="${str l}" ${rim}/></g>
          <g id="${prefix}-right"><rect x="${str (r + l)}" y="${str centerY}" width="${str r}" height="${str l}" ${bg opacity}/><rect x="${str (f - 1)}" y="${str centerY}" width="1" height="${str l}" ${rim}/></g>
          <rect id="${prefix}-center" x="${str r}" y="${str centerY}" width="${str l}" height="${str l}" ${bg opacity}/>
        '';
    in
    writeText "plasmoidheading.svg" (
      header
      + side "header" 0 true
      + side "footer" (f + 20) false
      + marginHints "" 6 (2 * f + 60)
      + "</svg>\n"
    );
in
linkFarm "breeze-clean-rounded-dialogs" {
  # KWin blur on: what's normally used
  "translucent/dialogs/background.svg" = dialog { opacity = "0.8"; };
  "translucent/widgets/plasmoidheading.svg" = heading "0.45";
  # Compositing without blur: translucency would just look washed out
  "dialogs/background.svg" = dialog { opacity = "1"; };
  "widgets/plasmoidheading.svg" = heading "0.75";
  # Popups that ask for a solid background
  "solid/dialogs/background.svg" = dialog { opacity = "1"; };
  # No compositing: no shadows to draw
  "opaque/dialogs/background.svg" = dialog {
    opacity = "1";
    shadow = false;
  };
}
