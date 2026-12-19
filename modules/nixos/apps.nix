# Desktop applications and base CLI tools, system-wide.
{ inputs, pkgs, ... }:

{
  imports = [
    inputs.claude-desktop-nix-flake.nixosModules.default
    inputs.codex-desktop-linux.nixosModules.default
  ];

  programs.firefox.enable = true;
  programs.claude-desktop.enable = true;
  programs.codexDesktopLinux.enable = true;

  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    gh # GitHub CLI
    mission-center # Task Manager-style system monitor (CPU, GPU, RAM, disks, network)
    google-chrome
    slack
    # 26.05's Discord 1.0.159 hardcodes libopenh264-2.5.1, but its auto-updated core
    # module downloads 2.7.0, so H.264 streams from others never decode (black screen).
    # 1.0.168 expects 2.7.0 and pins its modules in the store, so they can't drift again.
    unstable.discord
    # Shows who's talking in a Discord voice channel. Discord's own overlay doesn't exist on
    # Linux; this draws a Wayland layer-shell surface, so it stays above games and windows.
    discover-overlay
    # iMessage via the Mac's BlueBubbles Server, over Tailscale (flake input)
    inputs.bubbles.packages.${pkgs.stdenv.hostPlatform.system}.default
    # The nixpkgs freefall package is a Dell laptop utility.
    inputs.freefall.packages.${pkgs.stdenv.hostPlatform.system}.default
    spotify
    zed-editor
    sublime-merge # git GUI
    moonlight-qt # view the Mac when it runs Sunshine
    kdePackages.krdc # view the Mac over its built-in Screen Sharing (VNC)
    # Video editor. Its installer is fetched from Blackmagic at build time (unfree, not
    # cached). It renders on the GPU through OpenCL: see hardware.amdgpu.opencl in the host.
    # Stay on free 21.0.x or older: 21.1 moved Python scripting to Studio, which ends the
    # Resolve MCP bridge (home/adam/davinci-resolve-mcp.nix).
    davinci-resolve
    handbrake # video transcoder (GUI `ghb` and HandBrakeCLI)
    gnumeric # light spreadsheet; opens and saves CSV directly, no import dialog
    kdePackages.filelight # disk usage map, to find what's filling a drive
    # Image editor modelled on Paint.NET (layers, effects, quick edits). 26.05's package
    # omits pango from its Linux runtime deps, so the text tool segfaults (nixpkgs#527173).
    unstable.pinta
    # Trim and join game clips, mix their audio tracks, export an MP4 (flake input)
    inputs.actionav.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
