# MCP server and CLI that lets AI agents see and drive the desktop: AT-SPI accessibility
# trees, screenshots, KWin window targeting, and Wayland input. Built from the release tag
# rather than through upstream's Claude Code plugin, which downloads prebuilt binaries at
# first start. Wired up in modules/nixos/computer-use.nix and home/adam/computer-use.nix.
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  dbus,
  nodejs,
  python3,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "computer-use-linux";
  version = "0.7.72";

  src = fetchFromGitHub {
    owner = "agent-sh";
    repo = "computer-use-linux";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ESWR4LSfLPTVvm6Q9euY3Fstal5TJ91zStksNV0DITo=";
  };

  cargoHash = "sha256-JWlVKPcfA+BTlYkwiii7/E1lYlCxBsuVccRLSbtFpJ0=";

  # The tests start private D-Bus daemons, the JavaScript REPL worker and Python fixtures.
  # They clear the environment before starting dbus-daemon, so it's only found in /usr/bin;
  # both files' calls are in #[cfg(test)] modules.
  postPatch = ''
    substituteInPlace src/test_sockets.rs src/remote_desktop.rs \
      --replace-fail 'Command::new("dbus-daemon")' 'Command::new("${lib.getExe' dbus "dbus-daemon"}")'
  '';
  # Unit tests only. The integration tests (tests/) drive compositor fixtures through Python
  # scripts with /usr/bin/python3 hardcoded throughout; with that patched, 8 of 13 passed and
  # the GNOME indicator one still failed in the sandbox.
  cargoTestFlags = [
    "--lib"
    "--bins"
  ];
  # Screenshot tests write captures under $HOME/.cache.
  preCheck = ''
    export HOME=$(mktemp -d)
  '';
  # These pass in upstream's CI but not in the build sandbox. The first five run /bin/sleep,
  # /bin/cat, /bin/true or /bin/false, which it doesn't have. The last four re-run the test
  # binary as a child with a cleared environment and stub tools, and fail there without a
  # message.
  checkFlags = map (test: "--skip=${test}") [
    "diagnostics_impl::tests::diagnostic_command_timeout_reaps_the_hung_process"
    "server::tests::completion_notification_handles_missing_and_failed_backends"
    "server::tests::other_compositors_keep_wtype_text_on_stdin"
    "server::tests::review_ambiguous_focused_roles_use_stdin_instead_of_password_rejection"
    "server::tests::review_inaccessible_fields_keep_short_text_on_private_stdin"
    "server::tests::pointer_coordinate_backend_dispatch_is_safe"
    "server::tests::untargeted_scroll_keeps_portal_start_error"
    "server::post_action_capture_tests::post_action_capture_executes_after_action_and_preserves_action_ok_on_capture_failure"
    "server::screenshot_file_tests::screenshot_file_output_writes_files_and_returns_no_image_content"
  ];
  nativeCheckInputs = [
    dbus
    nodejs
    python3
  ];

  meta = {
    description = "Linux desktop control for AI agents over MCP and CLI";
    homepage = "https://github.com/agent-sh/computer-use-linux";
    changelog = "https://github.com/agent-sh/computer-use-linux/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "computer-use-linux";
    platforms = lib.platforms.linux;
  };
})
