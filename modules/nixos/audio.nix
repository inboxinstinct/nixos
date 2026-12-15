{
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # The X11 bell module keeps PipeWire connected to Xwayland and exits on an X I/O error,
    # so an Xwayland crash (e.g. after a GPU reset) killed PipeWire, and apps that don't
    # reconnect (Claude Desktop) lost the microphone until restarted.
    extraConfig.pipewire."10-no-x11-bell"."context.properties"."module.x11.bell" = false;
  };
}
