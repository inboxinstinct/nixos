# Key service for the Path of Exile 2 combo overlay (pkgs/poe-key-overlay; the overlay itself
# runs as a user service, home/adam/poe-key-overlay.nix). Wayland doesn't let one app see the
# keys typed into another, so this reads the input devices and passes on only the skill keys.
#
# It only reads (never grabs, never writes), so the game and everything else still get every
# key. It runs as a throwaway user with read access to input devices and no network, starts
# when the overlay connects to its socket, and exits a minute after the overlay closes.
{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.poe-key-overlay ];

  systemd.sockets.poe-key-tap = {
    description = "Socket for the PoE key overlay's key service";
    wantedBy = [ "sockets.target" ];
    socketConfig = {
      ListenStream = "/run/poe-key-tap.sock";
      SocketUser = "adam"; # only adam's overlay can read the keys
      SocketMode = "0600";
    };
  };

  systemd.services.poe-key-tap = {
    description = "Forward PoE skill keypresses to the key overlay";
    serviceConfig = {
      ExecStart = "${pkgs.poe-key-overlay}/bin/poe-key-tap";
      DynamicUser = true;
      SupplementaryGroups = [ "input" ]; # read /dev/input/event*
      DevicePolicy = "closed";
      DeviceAllow = [ "char-input r" ];
      PrivateNetwork = true;
      RestrictAddressFamilies = [ "AF_UNIX" ];
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;
      RestrictNamespaces = true;
      RestrictRealtime = true;
      LockPersonality = true;
      CapabilityBoundingSet = "";
      SystemCallArchitectures = "native";
      SystemCallFilter = [ "@system-service" ];
      UMask = "0077";
    };
  };
}
