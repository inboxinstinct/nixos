# Sunshine: stream this desktop to Moonlight on the Mac (hardware-encoded, low latency)
{
  services.sunshine = {
    enable = true;
    capSysAdmin = true; # KMS capture, the only capture method that works on Plasma Wayland
    autoStart = true;
  };

  # Sunshine's ports (base 47989) only on the tailnet; `openFirewall` would open them on every interface
  networking.firewall.interfaces.tailscale0 = {
    allowedTCPPorts = [
      47984
      47989
      47990
      48010
    ];
    allowedUDPPorts = [
      47998
      47999
      48000
      48002
      48010
    ];
  };
}
