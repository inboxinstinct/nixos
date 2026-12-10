# Sublime Merge: the Nightfall theme and settings from the Mac, so both machines match.
# Home Manager has no Sublime Merge module, so the files go into Packages/User directly.
{ config, lib, ... }:

let
  userDir = "sublime-merge/Packages/User";
  themeFiles = [
    "Nightfall Merge.sublime-theme"
    "Nightfall.sublime-color-scheme"
    "Commit Message - Nightfall Merge.sublime-settings"
    "Diff - Nightfall Merge.sublime-settings"
    "File Mode - Nightfall Merge.sublime-settings"
    "Git Output - Nightfall Merge.sublime-settings"
    "Widget - Nightfall Merge.sublime-settings"
  ];
in
{
  xdg.configFile =
    lib.genAttrs (map (f: "${userDir}/${f}") themeFiles) (name: {
      source = ./sublime-merge + "/${baseNameOf name}";
    })
    // {
      # Sublime Merge's settings screen writes this file, so link it to the repo copy rather
      # than a read-only store path: changes made in the app land here, ready to commit.
      "${userDir}/Preferences.sublime-settings".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos/home/adam/sublime-merge/Preferences.sublime-settings";
    };
}
