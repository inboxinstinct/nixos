# Data drives shared with the Windows install.
{ config, ... }:

{
  # The 8 TB "HD" drive (Windows H:). Game clips live in Clips/<Game>/, laid out by AMD
  # Adrenaline on Windows and continued by the replay buffer in home/adam/clips.nix.
  # Kept NTFS so Windows can still read it. fsType is the kernel's ntfs3: "ntfs" would add
  # ntfs-3g, whose mount.ntfs helper takes over and mounts through FUSE instead.
  # No `force`: if Windows leaves the volume dirty (Fast Startup, hibernation, a crash),
  # ntfs3 refuses to mount it. Fix that with `chkdsk H: /f` in Windows, not ntfsfix.
  fileSystems."/mnt/hd" = {
    device = "/dev/disk/by-label/HD";
    fsType = "ntfs3";
    noCheck = true; # Linux has no real NTFS fsck; repairs are chkdsk's job
    options = [
      "uid=${toString config.users.users.adam.uid}"
      "gid=${toString config.users.groups.users.gid}"
      "umask=022"
      "windows_names" # refuse names Windows can't open (: ? * " etc.)
      "noatime"
      "nofail" # boot carries on without it
    ];
  };
}
