# KDE Plasma 6 on Wayland, plus the system-wide pieces of the desktop look.
# Per-user Plasma settings are in home/adam/plasma (plasma-manager).
{ pkgs, ... }:

{
  services.xserver.enable = true;
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  # No DrKonqi (KDE's crash reporter). It's a required Plasma package, so mask its units
  # instead: popups for harmless crashes (Discord and PipeWire at logout, Claude Desktop's
  # `plasmashell --version` probe), a login-time replay of every old crash, a crash loop of
  # its own during logout, and uploads to KDE. systemd-coredump still records every crash
  # (`coredumpctl list`). The coredump cleanup timer stays enabled.
  systemd.services."drkonqi-coredump-processor@".enable = false;
  systemd.user.sockets.drkonqi-coredump-launcher.enable = false;
  systemd.user.services.drkonqi-coredump-pickup.enable = false;
  systemd.user.paths.drkonqi-sentry-postman.enable = false;
  systemd.user.timers.drkonqi-sentry-postman.enable = false;

  # Run Electron apps (Slack, Discord) natively on Wayland: single screen-share picker, sharper text
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  services.printing.enable = true;

  # Mac-style layout, own identity
  environment.systemPackages = with pkgs; [
    colloid-icon-theme
    colloid-gtk-theme
    apple-cursor
    application-title-bar # active app name in the top bar
  ];

  fonts.packages = with pkgs; [
    inter # UI font, close to Apple's San Francisco
    jetbrains-mono

    # Display fonts for mix artwork and thumbnails (wide/techno DnB look, late-night Tokyo).
    orbitron
    departure-mono # pixel mono, early-2000s digital look
    major-mono-display
    # Not cached by Hydra: the first build downloads the whole google/fonts repo,
    # but only these families are installed.
    (google-fonts.override {
      fonts = [
        "Unbounded"
        "Syncopate"
        "Michroma"
        "Space Grotesk"
        "Space Mono"
        "Zen Kaku Gothic New"
      ];
    })
  ];
}
