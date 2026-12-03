{
  time.timeZone = "America/New_York";

  # Every LC_* category follows LANG; the installer's per-category copies were redundant.
  i18n.defaultLocale = "en_US.UTF-8";

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };
}
