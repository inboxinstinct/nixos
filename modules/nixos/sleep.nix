# Waking from suspend (S3) with the mouse and keyboard.
{
  # The receivers (G703, K830) have wakeup enabled, but they sit behind USB 2 hubs whose
  # wakeup is off by default. The kernel only sets a hub's remote-wakeup feature when the
  # hub's own power/wakeup is enabled (usb_port_suspend in drivers/usb/core/hub.c), and a
  # suspended hub without it doesn't pass a device's wake signal upstream, so only the power
  # button could wake the PC. Root hubs (devpath 0) are left alone: their flag only adds
  # wake-on-plug/unplug (xhci_bus_suspend), not device wake. USB 3 hubs carry no receivers.
  # "add" also covers resume, since hubs that lost power re-enumerate.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{bDeviceClass}=="09", ATTR{speed}=="480", ATTR{devpath}!="0", ATTR{power/wakeup}="enabled"
  '';
}
