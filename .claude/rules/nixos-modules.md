---
paths:
  - "modules/nixos/**"
  - "hosts/nixos/**"
---

# System modules

- udev: `DEVTYPE` is a property, matched as `ENV{DEVTYPE}`. Only `KERNEL`, `SUBSYSTEM`,
  `DRIVER`, `ATTR{}` and the like are bare keys. Check `man udev` for match keys.
- Identify disks by label, UUID or model (`/dev/disk/by-*`), never by kernel name: the
  `/dev/nvme*` names swap between boots.
