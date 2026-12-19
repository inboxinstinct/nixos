# Kdenlive, with its AI features ready without its own installer: Whisper speech-to-text
# (subtitles, transcript editing), SeamlessM4T translation, and SAM2 object masks.
#
# Kdenlive normally pip-installs these at runtime into ~/.local/share/kdenlive/venv (and
# venv-sam for SAM2), and only offers CUDA PyTorch. It only checks that venv/bin/python3 and pip3 exist and that every package
# its requirements files name is installed (data/scripts/checkpackages.py), so a Nix-built
# Python environment linked there counts as installed. Its PyTorch is the ROCm build, so the
# models run on the RX 7900; PyTorch's ROCm backend answers to torch.cuda, which is what
# Kdenlive's scripts ask for. Model weights are still downloaded by Kdenlive on first use.
{ pkgs, ... }:

let
  # Its SAM2 requirement is named "SAM-2" in a comment (the package is fetched by URL), and
  # the check looks that name up among installed packages; nixpkgs' sam2 registers as "sam2".
  kdenlive = pkgs.kdePackages.kdenlive.overrideAttrs (prevAttrs: {
    postPatch = (prevAttrs.postPatch or "") + ''
      substituteInPlace data/scripts/automask/requirements-sam.txt \
        --replace-fail '# SAM-2' '# sam2'
    '';
  });

  # The same override nixpkgs' torchWithRocm makes, applied to the whole set so Whisper,
  # SAM2 and torchvision use it too. All of it is in the binary cache.
  python = pkgs.python3.override {
    self = python;
    packageOverrides = final: prev: {
      torch = prev.torch.override {
        triton = final.triton-no-cuda;
        rocmSupport = true;
        cudaSupport = false;
      };
    };
  };

  aiEnv = python.withPackages (ps: [
    ps.pip # Kdenlive refuses a venv without pip3
    # scripts/whisper/requirements-whisper.txt
    ps.openai-whisper
    ps.srt
    # scripts/whisper/requirements-seamless.txt (translation)
    ps.sentencepiece
    ps.protobuf
    ps.transformers
    # scripts/automask/requirements-sam.txt
    ps.sam2
    ps.opencv-python
    ps.torch
    ps.torchvision
  ]);
in
{
  home.packages = [ kdenlive ];

  # Speech-to-text uses venv, object masks venv-sam (SamInterface::getVenvPath). One
  # environment serves both.
  xdg.dataFile."kdenlive/venv".source = aiEnv;
  xdg.dataFile."kdenlive/venv-sam".source = aiEnv;

  # Vertical 1440x2560 at 60 fps, for TikToks cut from the 3456x1440 game clips (their height
  # is 1440). MLT's largest vertical profile is vertical_hd_60 (1080x1920); this is that
  # profile scaled up. Kdenlive lists custom profiles from here (ProfileRepository).
  xdg.dataFile."kdenlive/profiles/vertical_1440p_60".text = ''
    description=Vertical 1440p 60 fps
    frame_rate_num=60
    frame_rate_den=1
    width=1440
    height=2560
    progressive=1
    sample_aspect_num=1
    sample_aspect_den=1
    display_aspect_num=9
    display_aspect_den=16
    colorspace=709
  '';

  # 4:3 at the clips' full 1440-line height: zooming a 3456x1440 clip to fill it keeps
  # native pixels, and TikTok letterboxes it itself.
  xdg.dataFile."kdenlive/profiles/landscape_4x3_1440p_60".text = ''
    description=4:3 1440p 60 fps
    frame_rate_num=60
    frame_rate_den=1
    width=1920
    height=1440
    progressive=1
    sample_aspect_num=1
    sample_aspect_den=1
    display_aspect_num=4
    display_aspect_den=3
    colorspace=709
  '';

  # Run Whisper and SAM2 on the RX 7900 XT (default "cpu"). The value is the torch device
  # Kdenlive's checkgpu.py lists: cuda:0 is the 7900 XT, cuda:1 the 7900X's iGPU. Read from
  # kdenlivesettings.kcfg (speech/whisperDevice, samDevice) and what the Plugins page writes.
  programs.plasma.configFile.kdenliverc = {
    speech = {
      whisperDevice = "cuda:0";
      samDevice = "cuda:0";
    };

    # New projects make proxy clips for anything wider than 1000 px. The AV1 game clips have a
    # keyframe every 2 s and Kdenlive decodes AV1 on the CPU (MLT gets dav1d, which has no
    # VA-API path), so every scrub decoded up to 120 frames. Proxies are all-intra H.264, made
    # on the GPU, with every audio stream kept; renders still use the originals. The command is
    # Kdenlive's x264-vaapi-scale profile (data/encodingprofiles.rc) minus its trailing
    # hwupload, which fails on frames that scale_vaapi already left on the GPU ("A hardware
    # device reference is required"). Measured: 3.6 s per 20 s of a 3456x1440 AV1 clip. 1280
    # wide rather than the default 640, so a vertical crop of a proxy is sharp enough to edit.
    project = {
      enableproxy = true;
      generateproxy = true;
      proxyminsize = 1000;
      proxyscale = 1280;
      proxyparams = "-hwaccel vaapi -hwaccel_output_format vaapi -i -vf scale_vaapi=w=%width:h=-2:format=nv12 -vsync 1 -c:v h264_vaapi -g 1 -bf 0 -qp 26 -c:a aac -ab 128k";
      proxyextension = "mov";
    };
  };
}
