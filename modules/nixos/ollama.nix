# Ollama for the mainlinearticles fact-check pipeline (~/Projects/mainlinearticles), which
# calls it on 127.0.0.1:11434. ROCm build so gemma3:27b runs on the RX 7900 XTX (gfx1100 is
# natively supported, no rocmOverrideGfx). Models live in the service's state dir, pulled
# by ollama-model-loader, not in the project folder.
{ pkgs, ... }:

{
  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;
    loadModels = [ "gemma3:27b" ];
  };
}
