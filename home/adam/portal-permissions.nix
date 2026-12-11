# Pre-grant xdg-desktop-portal permissions that the portal's own dialogs fail to remember.
#
# Steam drives the desktop with the Steam Controller through the RemoteDesktop portal (input
# only). It is a host app, so the portal sees an empty app ID, and Steam never hands back the
# restore token from "Allow", so xdg-desktop-portal-kde asked again on every controller config
# change. KDE's portal skips the dialog for an app ID listed as "yes" in the permission store's
# kde-authorized/remote-desktop entry (isAppMegaAuthorized in src/remotedesktop.cpp). The empty
# ID covers every unsandboxed host app (Flatpaks still ask); no module manages this store, so a
# oneshot writes the entry at login. SetPermission replaces it, so reruns are idempotent.
{ lib, pkgs, ... }:

{
  systemd.user.services.portal-permissions = {
    Unit = {
      Description = "Pre-grant xdg-desktop-portal permissions";
      After = [ "xdg-permission-store.service" ];
      Wants = [ "xdg-permission-store.service" ];
    };
    Service = {
      Type = "oneshot";
      # Args: table, create table, entry id, app ID ("" = host apps), permissions.
      ExecStart = lib.getExe (
        pkgs.writeShellApplication {
          name = "portal-permissions";
          runtimeInputs = [ pkgs.systemd ];
          text = ''
            busctl --user call org.freedesktop.impl.portal.PermissionStore \
              /org/freedesktop/impl/portal/PermissionStore org.freedesktop.impl.portal.PermissionStore \
              SetPermission sbssas kde-authorized true remote-desktop "" 1 yes
          '';
        }
      );
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
