```text
       __
  ___ /\_\   __  _   ___     ____         adam@nixos
/' _ `\/\ \ /\ \/'\ / __`\  /',__\        ───────────────────────────────────
/\ \/\ \ \ \\/>  <//\ \L\ \/\__, `\       os        NixOS 26.05, one flake
\ \_\ \_\ \_\/\_/\_\ \____/\/\____/       desktop   KDE Plasma 6 on Wayland
 \/_/\/_/\/_/\//\/_/\/___/  \/___/        home      Home Manager + plasma-manager
                                          boot      Lanzaboote (Secure Boot)
   λ  declarative all the way down        kernel    linuxPackages_latest
                                          gpu       Radeon RX 7900 XT (ROCm)
   ░░▒▒▓▓██████████████████▓▓▒▒░░         shell     bash, starship, ghostty
```

My desktop, described in Nix. Everything on this machine, from the boot loader to the dock
icons, comes from this flake. The rule is simple: if it can be declared, it's declared here.
Only secrets and one-time logins (Secure Boot keys, Tailscale) are set up by hand.

## Highlights

- **Mac-style Plasma, fully declarative.** A top bar with the active app's name and global
  menu, a floating dock that gets out of the way, and a trimmed Breeze theme. Panels, fonts,
  shortcuts and mouse settings all live in [`home/adam/plasma`](home/adam/plasma), via
  [plasma-manager](https://github.com/nix-community/plasma-manager).
- **Secure Boot with a Windows dual-boot.** [Lanzaboote](https://github.com/nix-community/lanzaboote)
  signs every generation, so Secure Boot stays on for Windows 11 and NixOS boots alongside it.
- **Gaming.** Steam, GameMode, MangoHud, LACT for GPU fan curves, the latest kernel for RDNA3
  fixes, and a Wine dev release built from source ([`overlays`](overlays/default.nix)).
- **Streaming.** Sunshine streams the desktop to Moonlight, with its ports open only on the
  Tailscale interface.
- **Ctrl + mouse buttons switch virtual desktops**, using keyd ([`keyd.nix`](modules/nixos/keyd.nix)).
- **Local LLMs.** Ollama on ROCm, with models pulled declaratively.
- **Login that works on the first try.** Steam and Discord autostart only once the network and
  the tray are up ([`autostart.nix`](home/adam/autostart.nix)). The crash-reporter popups are off.

## Layout

```text
flake.nix               inputs, and the outputs below
hosts/nixos/            this machine only: boot, kernel, hostname, hardware
modules/nixos/          system features, one concern per file
home/adam/              Home Manager: shell, git, ssh, ghostty, autostart
  plasma/               the KDE desktop (plasma-manager) and its theme
overlays/               pkgs.unstable.* and package overrides
```

Each module does one thing and says why in its comments, so most files can be copied into
another config on their own.

## Using it

```sh
nh os switch              # build and switch (aliased to `rebuild`)
nix fmt                   # format with nixfmt
nix flake check           # formatting, statix, deadnix, and a full system build
nix develop               # nixfmt, statix, deadnix, nixd (or let direnv load it)
```

This is a personal config for one machine, so `hosts/nixos/hardware-configuration.nix` won't
match yours. Borrow modules rather than switching to the whole flake.

## Credits

Built on [nixpkgs](https://github.com/NixOS/nixpkgs),
[Home Manager](https://github.com/nix-community/home-manager),
[plasma-manager](https://github.com/nix-community/plasma-manager),
[Lanzaboote](https://github.com/nix-community/lanzaboote) and [nh](https://github.com/nix-community/nh).
The layout follows community configs such as
[Misterio77/nix-config](https://github.com/Misterio77/nix-config) and
[ryan4yin/nix-config](https://github.com/ryan4yin/nix-config).

## License

[MIT](LICENSE). The `breeze-clean` Plasma theme is a modified copy of KDE's Breeze and stays
LGPL-2.0-or-later ([NOTICE](NOTICE)).
