# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # EFI boot loader: Lanzaboote (a Secure Boot-signing systemd-boot), configured below.
  boot.loader.efi.canTouchEfiVariables = true;
  # Keep /boot from filling up with old generations (Lanzaboote reuses this limit)
  boot.loader.systemd-boot.configurationLimit = 10;

  # Secure Boot via Lanzaboote (see TODO.md). It replaces the systemd-boot module with a
  # signing version of it, so systemd-boot itself stays off. Keys live in pkiBundle and
  # must exist BEFORE the first rebuild: `sudo sbctl create-keys`.
  boot.loader.systemd-boot.enable = false;
  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };

  # Latest kernel: newer amdgpu fixes for RDNA3 (RX 7900) GPU hangs and queue resets.
  # On 6.18 LTS, CS2 hung the GPU and the per-queue reset failed (2026-12-01).
  # If a new kernel misbehaves, pick an older generation in the boot menu.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  # Wake from sleep/off with a magic packet (Moonlight's "Wake PC" on the Mac). LAN only: the
  # broadcast doesn't cross Tailscale. Applied via a systemd .link file, which NetworkManager leaves alone.
  networking.interfaces.eno1.wakeOnLan.enable = true;

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  services.xserver.enable = true;

  # Enable the KDE Plasma Desktop Environment.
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

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  # Mac call audio bridge: hear the Mac's calls on this PC's headphones and talk through this PC's mic.
  # Roc streams over UDP with FEC (SSH/TCP would add jitter); the Mac side is roc-vad's virtual devices.
  # A separate PipeWire client instance rather than pipewire.conf.d, so `mac-audio on|off` can start
  # and stop it without restarting the audio server. Ports and encoding (44.1k stereo, rs8m) are the
  # defaults on both ends.
  systemd.user.services.roc-mac = let
    macIp = "100.x.y.z"; # adams-macbook-pro on the tailnet
    conf = (pkgs.formats.json { }).generate "roc-mac.conf" {
      "context.spa-libs" = {
        "audio.convert.*" = "audioconvert/libspa-audioconvert";
        "support.*" = "support/libspa-support";
      };
      "context.modules" = [
        { name = "libpipewire-module-rt"; flags = [ "ifexists" "nofail" ]; }
        { name = "libpipewire-module-protocol-native"; }
        { name = "libpipewire-module-client-node"; }
        { name = "libpipewire-module-adapter"; }
        # Mac's call audio in; its playback stream autoconnects to the default sink (headphones)
        { name = "libpipewire-module-roc-source";
          args = {
            "local.ip" = "0.0.0.0";
            "sess.latency.msec" = 100; # 200 default; the tailnet path is direct (~10 ms)
            "source.props" = { "node.name" = "roc-from-mac"; "node.description" = "Mac call audio"; };
          };
        }
        # Sink that streams to the Mac's virtual mic
        { name = "libpipewire-module-roc-sink";
          args = {
            "remote.ip" = macIp;
            "sink.props" = { "node.name" = "roc-to-mac"; "node.description" = "Mac mic (Roc)"; };
          };
        }
        # roc-sink doesn't autoconnect to anything, so feed it the default mic
        { name = "libpipewire-module-loopback";
          args = {
            "node.description" = "Mic to Mac";
            "audio.position" = [ "FL" "FR" ];
            "capture.props" = { "node.name" = "roc-mic-capture"; };
            "playback.props" = { "node.name" = "roc-mic-playback"; "target.object" = "roc-to-mac"; "node.dont-reconnect" = true; };
          };
        }
      ];
    };
  in {
    description = "Roc audio bridge to the Mac (call audio in, mic out)";
    requires = [ "pipewire.service" ];
    after = [ "pipewire.service" ];
    partOf = [ "pipewire.service" ];
    # Block sleep while running: PowerDevil's 15-minute idle suspend doesn't count audio as activity,
    # so a call on the Mac would go silent mid-call. PowerDevil honours logind sleep blocks;
    # display-off still happens.
    serviceConfig.ExecStart = "${config.systemd.package}/bin/systemd-inhibit --what=sleep --who=roc-mac"
      + " --why='Mac audio bridge is on' ${config.services.pipewire.package}/bin/pipewire -c ${conf}";
    # No wantedBy: off until `mac-audio on`
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."adam" = {
    isNormalUser = true;
    description = "Adam";
    extraGroups = [ "networkmanager" "wheel" "kvm"];
    packages = with pkgs; [
      kdePackages.kate
    #  thunderbird
    ];
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  programs.nix-ld.enable = true;

  # Tailscale: private network between your devices. Log in once with `sudo tailscale up`.
  services.tailscale = {
    enable = true;
    openFirewall = true; # direct peer-to-peer connections instead of relays
    # --ssh: Tailscale SSH (log in from your devices, no SSH keys)
    # --operator: lets adam connect/disconnect without sudo (used by tson and the tray toggle)
    extraSetFlags = [ "--ssh" "--operator=adam" ];
  };
  # Sunshine: stream this desktop to Moonlight on the Mac (hardware-encoded, low latency)
  services.sunshine = {
    enable = true;
    capSysAdmin = true; # KMS capture, the only capture method that works on Plasma Wayland
    autoStart = true;
  };
  # Tailnet-only ports: Sunshine (base 47989; `openFirewall` would open them on every interface)
  # and the Roc receiver for the Mac audio bridge (source, repair, control)
  networking.firewall.interfaces.tailscale0 = {
    allowedTCPPorts = [ 47984 47989 47990 48010 ];
    allowedUDPPorts = [ 47998 47999 48000 48002 48010 10001 10002 10003 ];
  };
  # Spotify: local file sync (TCP 57621) and Spotify Connect device discovery (mDNS, UDP 5353)
  networking.firewall.allowedTCPPorts = [ 57621 ];
  networking.firewall.allowedUDPPorts = [ 5353 ];

  # systemd-resolved lets Tailscale's MagicDNS (e.g. `ssh adam@nixos`) and NetworkManager share DNS cleanly
  services.resolved.enable = true;

  # Remember the sudo password for 15 minutes, shared across all terminals
  security.sudo.extraConfig = ''
    Defaults timestamp_timeout=15
    Defaults timestamp_type=global
  '';

  # Run Electron apps (Slack, Discord) natively on Wayland: single screen-share picker, sharper text
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  nix.optimise.automatic = true; # dedupe the store

  # nh: nicer rebuilds (`nh os switch`) and weekly cleanup of old generations
  programs.nh = {
    enable = true;
    flake = "/home/adam/nixos";
    clean.enable = true;
    clean.extraArgs = "--keep-since 7d --keep 5";
  };

  # Ctrl + mouse buttons for virtual desktops. keyd shares Ctrl state between the
  # keyboards and the G703 because they're in one config; plain buttons are untouched.
  # Emergency exit if input ever breaks: hold Backspace+Escape+Enter.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" "m:046d:4086" ]; # all keyboards + Logitech G703
      settings.control = {
        mouse1 = "C-M-left"; # Ctrl+Mouse4: desktop left
        mouse2 = "C-M-right"; # Ctrl+Mouse5: desktop right
        mouseback = "C-M-left";
        mouseforward = "C-M-right";
        # Ctrl+Middle: Grid View (all desktops). Emits Ctrl+Meta+G, bound in plasma.nix, rather
        # than Meta+G: dropping the held Ctrl to send Meta+G raced with KWin and often missed.
        middlemouse = "C-M-g";
      };
    };
  };

  # Ollama for the mainlinearticles fact-check pipeline (~/Projects/mainlinearticles), which
  # calls it on 127.0.0.1:11434. ROCm build so gemma3:27b runs on the RX 7900 XTX (gfx1100 is
  # natively supported, no rocmOverrideGfx). Models live in the service's state dir, pulled
  # by ollama-model-loader, not in the project folder.
  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;
    loadModels = [ "gemma3:27b" ];
  };

  # Install
  programs.firefox.enable = true;
  programs.steam.enable = true;
  programs.gamemode.enable = true;
  services.lact.enable = true; # AMD GPU fan curves / monitoring
  programs.claude-desktop.enable = true;
  programs.codexDesktopLinux.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
   environment.systemPackages = with pkgs; [
     vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
     wget
     git
     gh # GitHub CLI
     sbctl # Secure Boot key management (Lanzaboote)
     nixfmt
     mangohud
     protonup-qt
     mission-center # Task Manager-style system monitor (CPU, GPU, RAM, disks, network)
     wine-latest # Wine 11.22 built from source (64-bit WoW64, runs 32-bit apps too)
     winetricks-latest
     google-chrome
     slack
     discord
     bubbles # iMessage via the Mac's BlueBubbles Server, over Tailscale (flake input)
     # `mac-audio on|off|status`: the Roc bridge (roc-mac above) plus the Mac's roc-vad devices,
     # so the Mac only shows "PC headphones"/"PC mic" while the bridge is actually running.
     # Full roc-vad path because macOS's non-interactive SSH PATH lacks /usr/local/bin.
     (writeShellApplication {
       name = "mac-audio";
       runtimeInputs = [ systemd openssh ];
       text = ''
         onmac() { ssh -o ConnectTimeout=5 mac "$@"; }
         macdevs() {
           onmac "/usr/local/bin/roc-vad device $1 --uid roc-pc-headphones >/dev/null; /usr/local/bin/roc-vad device $1 --uid roc-pc-mic >/dev/null" \
             || echo "Couldn't reach the Mac; its Roc devices are unchanged" >&2
         }
         case "''${1:-status}" in
           on) systemctl --user start roc-mac && macdevs enable && echo "Mac audio bridge on" ;;
           off) systemctl --user stop roc-mac; macdevs disable; echo "Mac audio bridge off" ;;
           status) systemctl --user is-active roc-mac || true; onmac /usr/local/bin/roc-vad device list || true ;;
           *) echo "usage: mac-audio on|off|status" >&2; exit 1 ;;
         esac
       '';
     })
     spotify
     zed-editor
     sublime-merge # git GUI
     moonlight-qt # view the Mac when it runs Sunshine
     kdePackages.krdc # view the Mac over its built-in Screen Sharing (VNC)

     # Desktop look: Mac-style layout, own identity
     colloid-icon-theme
     colloid-gtk-theme
     apple-cursor
     application-title-bar # active app name in the top bar
   ];

  fonts.packages = with pkgs; [
    inter # UI font, close to Apple's San Francisco
    jetbrains-mono
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

}
