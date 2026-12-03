{
  networking.networkmanager.enable = true;

  # systemd-resolved lets Tailscale's MagicDNS (e.g. `ssh adam@nixos`) and NetworkManager share DNS cleanly
  services.resolved.enable = true;

  # Tailscale: private network between your devices. Log in once with `sudo tailscale up`.
  services.tailscale = {
    enable = true;
    openFirewall = true; # direct peer-to-peer connections instead of relays
    # --ssh: Tailscale SSH (log in from your devices, no SSH keys)
    # --operator: lets adam connect/disconnect without sudo (used by tson and the tray toggle)
    extraSetFlags = [
      "--ssh"
      "--operator=adam"
    ];
  };

  # Spotify: local file sync (TCP 57621) and Spotify Connect device discovery (mDNS, UDP 5353)
  networking.firewall.allowedTCPPorts = [ 57621 ];
  networking.firewall.allowedUDPPorts = [ 5353 ];
}
