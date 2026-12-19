# MCP server for DaVinci Resolve (the Python "live" server, compound mode). The free edition
# has no external scripting, so the server reaches Resolve through upstream's in-app bridge:
# a script run from Workspace > Scripts that serves Resolve's API on loopback, authenticated
# with a token. Wired up in home/adam/davinci-resolve-mcp.nix.
#
# Upstream expects a writable git checkout and writes its logs and preferences under
# <checkout>/logs, so `logs` here is a symlink to `logDir`, which the caller sets to a
# per-user state directory (the wrapper creates it).
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  python3,
  makeWrapper,
  ffmpeg,
  davinci-resolve,
  logDir ? null,
}:

let
  python = python3.override {
    self = python;
    packageOverrides = _final: prev: {
      # Upstream requires mcp>=1.30,<2: 2.x dropped mcp.server.fastmcp, and 26.05 has 1.26.
      # 1.30's dependencies are the same as 1.26's.
      mcp = prev.mcp.overridePythonAttrs (_old: rec {
        version = "1.30.0";
        src = fetchFromGitHub {
          owner = "modelcontextprotocol";
          repo = "python-sdk";
          tag = "v${version}";
          hash = "sha256-EkmTqsK+vBJcURuwFkhtNJMFgtzgw/7Cd+Fpav4P/ko=";
        };
      });
    };
  };

  pythonEnv = python.withPackages (ps: [
    ps.mcp
    # mcp[cli]
    ps.typer
    ps.python-dotenv
    # Colour pre-balance, reference-still matching, sound-density audit
    ps.numpy
  ]);

  # Checked when building, not when evaluating, so `.override { logDir = …; }` still works.
  logDir' =
    if logDir == null then
      throw "davinci-resolve-mcp: override logDir with a writable directory"
    else
      lib.escapeShellArg logDir;
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "davinci-resolve-mcp";
  version = "11.4.0";

  src = fetchFromGitHub {
    owner = "samuelgursky";
    repo = "davinci-resolve-mcp";
    tag = "v${finalAttrs.version}";
    hash = "sha256-cWibOCgTbVe3qvvJJnquzkSUFYEZhNS2Wu3NRE/6dUQ=";
  };

  # The server checks Resolve is running by matching process command lines against known
  # install paths (/opt/resolve/bin/resolve…). Without this it never finds Nix's Resolve and
  # refuses every call with "Resolve not running".
  postPatch = ''
    substituteInPlace src/utils/resolve_runtime.py \
      --replace-fail 'RESOLVE_PROCESS_PATTERNS = (' 'RESOLVE_PROCESS_PATTERNS = (
        "${davinci-resolve.davinci}/bin/resolve",  # NixOS'
  '';

  nativeBuildInputs = [ makeWrapper ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    root=$out/share/davinci-resolve-mcp
    mkdir -p $root
    cp -r . $root
    rm -rf $root/tests $root/.github $root/logs
    ln -s ${logDir'} $root/logs

    # Updates come through this package, not upstream's GitHub release check. The bridge is
    # the only way into the free edition, so it's forced: a bridge that isn't running then
    # says so instead of falling back to external scripting, which free Resolve refuses.
    makeWrapper ${lib.getExe pythonEnv} $out/bin/davinci-resolve-mcp \
      --add-flags $root/src/server.py \
      --run "mkdir -p ${logDir'}" \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg ]} \
      --set DAVINCI_RESOLVE_MCP_UPDATE_CHECK 0 \
      --set DAVINCI_RESOLVE_BRIDGE 1

    runHook postInstall
  '';

  passthru = {
    inherit python pythonEnv;
    # Agent skills (grading, editing, conforming, delivery…), with doc links made absolute.
    # From the source, so using them doesn't make evaluation build the package.
    skillsDir = "${finalAttrs.src}/plugins/davinci-resolve-mcp/skills";
  };

  meta = {
    description = "MCP server for DaVinci Resolve";
    homepage = "https://github.com/samuelgursky/davinci-resolve-mcp";
    changelog = "https://github.com/samuelgursky/davinci-resolve-mcp/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "davinci-resolve-mcp";
    platforms = lib.platforms.linux;
  };
})
