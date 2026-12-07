# KDE Plasma desktop, declared with plasma-manager.
# Options: https://nix-community.github.io/plasma-manager/options.xhtml
#
# plasma-manager only writes the settings listed here; anything else can still be
# changed in System Settings. Panels are the exception: they're rebuilt from this
# file whenever it changes, so edit panels here rather than in the GUI.

{ pkgs, ... }:

{
  # Breeze with no tile behind dock icons (only the running/active indicator lines), and
  # rounded translucent popups (./desktoptheme/rounded-dialogs.nix).
  home.file.".local/share/plasma/desktoptheme/breeze-clean" = {
    source = pkgs.symlinkJoin {
      name = "breeze-clean";
      paths = [
        ./desktoptheme/breeze-clean
        (pkgs.callPackage ./desktoptheme/rounded-dialogs.nix { })
      ];
    };
    # KSvg caches theme images by path and mtime, and every store file has mtime 1, so an
    # edited SVG would keep rendering from cache. Takes effect when plasmashell restarts.
    onChange = ''
      rm -f "$HOME/.cache/plasma_theme_breeze-clean.kcache" "$HOME/.cache/ksvg-elements"
    '';
  };

  programs.plasma = {
    enable = true;

    workspace = {
      lookAndFeel = "org.kde.breezedark.desktop";
      colorScheme = "BreezeDark";
      theme = "breeze-clean"; # Plasma style, from ./desktoptheme
      iconTheme = "Colloid-Dark";
      cursor.theme = "macOS";
      # Fetched at build time rather than committed: it's someone else's image from
      # wallhaven, so the public repo links to it instead of redistributing it.
      wallpaper = pkgs.fetchurl {
        url = "https://w.wallhaven.cc/full/96/wallhaven-966vqw.jpg";
        hash = "sha256-o43nRL7oogISckU4gj4WUaObyo7aC2njoye454Dwjkc=";
      };
    };

    fonts = {
      general = {
        family = "Inter";
        pointSize = 10;
      };
      fixedWidth = {
        family = "JetBrains Mono";
        pointSize = 10;
      };
    };

    # Start every login with a clean desktop; Steam and Discord autostart from ../autostart.nix instead.
    session.sessionRestore.restoreOpenApplicationsOnLogin = "startWithEmptySession";

    # Password only at the SDDM login after boot: single-user machine at home, so the lock
    # screen after idle or sleep was just friction. Meta+L still locks on demand.
    kscreenlocker = {
      autoLock = false;
      lockOnResume = false;
    };

    # PowerDevil's idle dim (KWin output dimming to 30%) wasn't lifted on activity, after
    # resume or otherwise, leaving the screen stuck dim. Display-off and sleep still apply.
    powerdevil.AC.dimDisplay.enable = false;

    # Ctrl+Meta+G is the keyd target for Ctrl+middle-click (see modules/nixos/keyd.nix). Keeping
    # Ctrl in the output means keyd never has to release the held Ctrl, which raced with
    # KWin and made the click work only sometimes.
    shortcuts.kwin."Grid View" = [
      "Meta+G"
      "Ctrl+Meta+G"
    ];

    kwin.virtualDesktops = {
      number = 3;
      rows = 1;
    };

    configFile = {
      # Focus stealing prevention Medium (default Low). Low activates every new window; Medium
      # only activates app windows backed by recent user input (an activation token). It can't
      # stop plasmashell: KWin hands privileged clients tokens stamped with the latest input
      # (xdgactivationv1.cpp), so Plasma's own popups are handled per widget (devicenotifier).
      # No plasma-manager option for it; checked kwin.kcfg (Windows/FocusStealingPreventionLevel).
      kwinrc.Windows.FocusStealingPreventionLevel = 2;

      # Plasma enables Do Not Disturb whenever a fullscreen window has focus (default true),
      # which held back the Clips "Clip saved" popup during games. Notifications should show
      # over fullscreen games. No plasma-manager option; checked libnotificationmanager's
      # donotdisturbsettings.kcfg (DoNotDisturb/WhenFullscreen).
      plasmanotifyrc.DoNotDisturb.WhenFullscreen = false;

      # The countdown line under a popup's header; the rounded glass popups look cleaner
      # without it. No plasma-manager option; checked notificationsettings.kcfg
      # (Notifications/ShowPopupTimeout).
      plasmanotifyrc.Notifications.ShowPopupTimeout = false;
    };

    # DaVinci Resolve opens maximized and asks for no title bar (_KDE_NET_WM_WINDOW_TYPE_OVERRIDE),
    # so there's nothing to grab to move or restore it. Forcing noborder off makes KWin
    # decorate it anyway (rules.cpp checkDecorationPolicy -> DecorationPolicy::Server).
    window-rules = [
      {
        description = "DaVinci Resolve: always give it a title bar";
        match.window-class = "resolve resolve";
        apply.noborder = {
          value = false;
          apply = "force";
        };
      }
    ];

    # Raw mouse input: flat acceleration. keyd re-emits the G703 as "keyd virtual pointer",
    # which is the device KDE actually moves the cursor with.
    input.mice = [
      {
        name = "keyd virtual pointer";
        vendorId = "0fac";
        productId = "1ade";
        accelerationProfile = "none";
      }
      {
        name = "Logitech G703 LS";
        vendorId = "046d";
        productId = "4086";
        accelerationProfile = "none";
      }
      {
        name = "Logitech K830";
        vendorId = "046d";
        productId = "404c";
        accelerationProfile = "none";
      }
    ];

    panels = [
      # Menu bar: active app (icon + name), its global menu, tray, clock.
      # Solid over maximized windows, translucent otherwise.
      {
        location = "top";
        height = 32;
        floating = false;
        opacity = "adaptive";
        widgets = [
          {
            applicationTitleBar = {
              layout.elements = [
                "windowIcon"
                "windowTitle"
              ];
              windowTitle = {
                source = "appName";
                hideEmptyTitle = true;
                undefinedWindowTitle = "Desktop";
                font.bold = true;
                margins = {
                  left = 6;
                  right = 8;
                };
              };
            };
          }
          { appMenu = { }; }
          { panelSpacer.expanding = true; }
          {
            systemTray = {
              icons = {
                spacing = "medium";
                scaleToFit = false; # keep tray icons at 22px in the 32px bar
              };
              items = {
                # Everyday status stays in the bar, alongside app icons (Discord, Steam, Claude…)
                shown = [
                  "org.kde.plasma.mediacontroller"
                  "org.kde.plasma.volume"
                  "org.kde.plasma.networkmanagement"
                  "org.kde.plasma.notifications"
                ];
                # Desktop PC: no battery or panel backlight; the rest is rarely needed.
                # Still one click away in the tray popup.
                hidden = [
                  "org.kde.plasma.battery"
                  "org.kde.plasma.brightness"
                  "org.kde.plasma.clipboard"
                  "org.kde.plasma.keyboardlayout"
                  "org.kde.plasma.manage-inputmethod"
                  "org.kde.plasma.printmanager"
                  "org.kde.plasma.weather"
                  "org.kde.kscreen"
                ];
              };
            };
          }
          {
            digitalClock = {
              date.enable = false; # date is in the tooltip and calendar popup
              time.format = "12h";
              calendar.firstDayOfWeek = "sunday";
            };
          }
        ];
      }

      # Dock: app launcher and pinned/running apps, macOS-style.
      # Moves out of the way when a window would cover it; returns when there's room.
      {
        location = "bottom";
        height = 52;
        floating = true;
        lengthMode = "fit";
        alignment = "center";
        hiding = "dodgewindows";
        opacity = "translucent";
        widgets = [
          {
            kickoff = {
              icon = "applications-all-symbolic";
              sortAlphabetically = true;
            };
          }
          {
            iconTasks = {
              launchers = [
                "applications:systemsettings.desktop"
                "preferred://filemanager"
                "applications:com.mitchellh.ghostty.desktop"
                "applications:io.missioncenter.MissionCenter.desktop"
                "preferred://browser"
              ];
              appearance = {
                showTooltips = true;
                highlightWindows = true; # hovering a task highlights its window
                indicateAudioStreams = true; # speaker badge on apps playing sound
                iconSpacing = "medium";
              };
              behavior = {
                grouping.method = "byProgramName";
                middleClickAction = "newInstance";
                wheel.switchBetweenTasks = false; # no accidental window cycling when scrolling
                # One dock across all 3 virtual desktops, like macOS
                showTasks.onlyInCurrentDesktop = false;
                unhideOnAttentionNeeded = true; # pop the dodging dock up when an app needs you
              };
            };
          }
        ];
      }
    ];
  };
}
