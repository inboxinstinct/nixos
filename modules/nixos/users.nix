{ pkgs, ... }:

{
  users.users.adam = {
    isNormalUser = true;
    # Pinned (it's what NixOS allocated) so other modules can refer to it: the NTFS mount's uid=.
    uid = 1000;
    description = "Adam";
    extraGroups = [
      "networkmanager"
      "wheel"
      "kvm"
    ];
    packages = [ pkgs.kdePackages.kate ];
  };

  # Remember the sudo password for 15 minutes, shared across all terminals
  security.sudo.extraConfig = ''
    Defaults timestamp_timeout=15
    Defaults timestamp_type=global
  '';
}
