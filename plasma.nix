# KDE Plasma desktop, declared with plasma-manager.
# Options: https://nix-community.github.io/plasma-manager/options.xhtml
#
# plasma-manager only writes the settings listed here; anything else can still be
# changed in System Settings. Panels are the exception: they're rebuilt from this
# file whenever it changes, so edit panels here rather than in the GUI.

{ config, lib, ... }:

{
  home.file = {
    # Breeze with no tile behind dock icons (only the running/active indicator lines)
    ".local/share/plasma/desktoptheme/breeze-clean".source = ./plasma/desktoptheme/breeze-clean;
  }
  # No DrKonqi crash popups or uploads to KDE. It reacted to harmless crashes (PipeWire and
  # Discord at logout, Claude Desktop's `plasmashell --version` probe) and crash-looped itself
  # during logout. Masking = symlinking the unit to /dev/null. systemd-coredump still records
  # every crash, so `coredumpctl list` keeps working for debugging.
  // lib.genAttrs
    (map (unit: ".config/systemd/user/${unit}") [
      "drkonqi-coredump-launcher.socket" # crash dialog the moment something crashes
      "drkonqi-coredump-pickup.service" # re-reports crashes from the last session at login
      "drkonqi-sentry-postman.path" # uploads crash reports to KDE
      "drkonqi-sentry-postman.timer"
    ])
    (_: { source = config.lib.file.mkOutOfStoreSymlink "/dev/null"; });

  programs.plasma = {
    enable = true;

    workspace = {
      lookAndFeel = "org.kde.breezedark.desktop";
      colorScheme = "BreezeDark";
      theme = "breeze-clean"; # Plasma style, from ./plasma/desktoptheme
      iconTheme = "Colloid-Dark";
      cursor.theme = "macOS";
      wallpaper = ./wallpapers/wallhaven-966vqw.jpg;
    };

    fonts = {
      general = { family = "Inter"; pointSize = 10; };
      fixedWidth = { family = "JetBrains Mono"; pointSize = 10; };
    };

    # Start every login with a clean desktop; Steam and Discord autostart from home.nix instead.
    session.sessionRestore.restoreOpenApplicationsOnLogin = "startWithEmptySession";

    kwin.virtualDesktops = {
      number = 3;
      rows = 1;
    };

    # Raw mouse input: flat acceleration. keyd re-emits the G703 as "keyd virtual pointer",
    # which is the device KDE actually moves the cursor with.
    input.mice = [
      { name = "keyd virtual pointer"; vendorId = "0fac"; productId = "1ade"; accelerationProfile = "none"; }
      { name = "Logitech G703 LS"; vendorId = "046d"; productId = "4086"; accelerationProfile = "none"; }
      { name = "Logitech K830"; vendorId = "046d"; productId = "404c"; accelerationProfile = "none"; }
    ];

    panels = [
      # Top bar: active app name, global menu, tray, clock
      {
        location = "top";
        height = 32;
        floating = false;
        widgets = [
          {
            applicationTitleBar = {
              layout.elements = [ "windowTitle" ];
              windowTitle = {
                source = "appName";
                hideEmptyTitle = true;
                undefinedWindowTitle = "Desktop";
                font.bold = true;
                margins = { left = 12; right = 8; };
              };
            };
          }
          "org.kde.plasma.appmenu"
          "org.kde.plasma.panelspacer"
          "org.kde.plasma.systemtray"
          {
            digitalClock = {
              date.enable = false;
              time.format = "12h";
            };
          }
        ];
      }

      # Dock: app grid launcher and pinned/running apps
      {
        location = "bottom";
        height = 52;
        floating = true;
        lengthMode = "fit";
        alignment = "center";
        widgets = [
          { kickoff.icon = "applications-all-symbolic"; }
          {
            iconTasks.launchers = [
              "applications:systemsettings.desktop"
              "preferred://filemanager"
              "applications:com.mitchellh.ghostty.desktop"
              "applications:io.missioncenter.MissionCenter.desktop"
              "preferred://browser"
            ];
          }
        ];
      }
    ];
  };
}
