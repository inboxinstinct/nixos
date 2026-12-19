# System side of computer-use-linux (the rest is in home/adam/computer-use.nix). Its absolute
# pointer is a uinput device: clicks land on exact screenshot pixels without a portal prompt.
# Steam's and Sunshine's udev rules already give the seat user an ACL on /dev/uinput, but this
# shouldn't depend on them.
{
  hardware.uinput.enable = true;
  users.users.adam.extraGroups = [ "uinput" ];
}
