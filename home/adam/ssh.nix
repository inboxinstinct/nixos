{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false; # HM's old implicit defaults are deprecated; OpenSSH's own defaults are fine
    settings = {
      # `ssh mac`: the MacBook over Tailscale (macOS Remote Login, key in ~/.ssh/id_ed25519).
      # Tailscale SSH can't serve from the macOS app, so this is plain sshd with a key.
      mac = {
        HostName = "adams-macbook-pro";
        User = "adamv";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = true;
      };
    };
  };
}
