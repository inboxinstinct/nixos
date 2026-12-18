# A click-through HUD that lights up Path of Exile 2 skill keys as they're pressed and steps
# through combos (poe_key_overlay.py), fed by a small key service (poe_key_tap.py) that
# forwards only those keys. Wired up in modules/nixos/poe-key-overlay.nix.
{
  lib,
  stdenvNoCC,
  python3,
  gtk3,
  gtk-layer-shell,
  gobject-introspection,
  wrapGAppsHook3,
  makeDesktopItem,
  copyDesktopItems,
  writeShellApplication,
  systemd,
}:

let
  python = python3.withPackages (ps: [
    ps.evdev
    ps.pygobject3
    ps.pycairo
  ]);

  # Start the overlay if it's off, stop it if it's on. It runs as a systemd user service
  # (home/adam/poe-key-overlay.nix), so toggling it is one systemctl call either way.
  toggle = writeShellApplication {
    name = "poe-key-overlay-toggle";
    runtimeInputs = [ systemd ];
    text = ''
      if systemctl --user is-active --quiet poe-key-overlay.service; then
        systemctl --user stop poe-key-overlay.service
      else
        systemctl --user start poe-key-overlay.service
      fi
    '';
  };
in
stdenvNoCC.mkDerivation {
  pname = "poe-key-overlay";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./poe_key_overlay.py
      ./poe_key_tap.py
    ];
  };

  nativeBuildInputs = [
    gobject-introspection
    wrapGAppsHook3
    copyDesktopItems
  ];
  buildInputs = [
    gtk3
    gtk-layer-shell
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "poe-key-overlay";
      desktopName = "PoE Key Overlay";
      comment = "Show or hide the combo key overlay";
      exec = "poe-key-overlay-toggle";
      icon = "input-keyboard";
      categories = [ "Game" ];
    })
  ];

  dontWrapGApps = true; # wrap the overlay alone below; the key service needs no GTK env

  installPhase = ''
    runHook preInstall
    install -Dm644 poe_key_overlay.py poe_key_tap.py -t $out/share/poe-key-overlay
    mkdir -p $out/bin
    ln -s ${toggle}/bin/poe-key-overlay-toggle $out/bin/poe-key-overlay-toggle
    runHook postInstall
  '';

  postFixup = ''
    makeWrapper ${python.interpreter} $out/bin/poe-key-overlay \
      "''${gappsWrapperArgs[@]}" \
      --add-flags "-I $out/share/poe-key-overlay/poe_key_overlay.py"
    makeWrapper ${python.interpreter} $out/bin/poe-key-tap \
      --add-flags "-I $out/share/poe-key-overlay/poe_key_tap.py"
  '';

  meta = {
    description = "Combo key overlay for Path of Exile 2";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "poe-key-overlay";
  };
}
