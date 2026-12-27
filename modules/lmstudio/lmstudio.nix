{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.workstation.lmstudio;

  # OpenSkydive harness: captures the screen, sends frames to the motor
  # server, injects mouse/keyboard input. Upstream ships no flake.
  openskydive = pkgs.python3Packages.buildPythonApplication {
    pname = "openskydive";
    version = "0.1.0a1-${inputs.openskydive.shortRev or "dirty"}";
    pyproject = true;
    src = inputs.openskydive;

    build-system = [ pkgs.python3Packages.setuptools ];
    dependencies = with pkgs.python3Packages; [
      requests
      pillow
      python-xlib
    ];

    nativeCheckInputs = [ pkgs.python3Packages.pytestCheckHook ];
    pythonImportsCheck = [ "openskydive" ];

    meta = {
      description = "Real-time computer use with the open-weight OpenSkydive motor model";
      homepage = "https://github.com/approximatelabs/OpenSkydive";
      license = lib.licenses.asl20;
      mainProgram = "openskydive";
    };
  };
in
{
  options.workstation.lmstudio = {
    enable = lib.mkEnableOption "LM Studio, a desktop GUI for running local LLMs";
    control.enable = lib.mkEnableOption "Allow AI to control your screen via streaming";

    package = lib.mkPackageOption pkgs "lmstudio" { };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      cfg.package
      # Watch VRAM usage to confirm models are fully offloaded to the GPU
      pkgs.nvtop
    ]
    ++ lib.optional cfg.control.enable openskydive;

    # LM Studio's Vulkan llama.cpp runtime needs a working Vulkan driver;
    # mesa (RADV) provides it on AMD.
    hardware.graphics.enable = lib.mkDefault true;
  };
}
