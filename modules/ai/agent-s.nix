{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.workstation.ai.agentS;
  py = pkgs.python3Packages;

  # Agent S3 from simular-ai/Agent-S. Upstream ships no flake.
  gui-agents = py.buildPythonApplication {
    pname = "gui-agents";
    version = "0.3.2-${inputs.agent-s.shortRev or "dirty"}";
    pyproject = true;
    src = inputs.agent-s;

    # Upstream caps Python at 3.12 without a known incompatibility; nixpkgs is newer.
    postPatch = ''
      substituteInPlace setup.py --replace-fail 'python_requires=">=3.9, <3.13",' ""
    '';

    build-system = [ py.setuptools ];

    # What gui_agents.s3 actually imports
    dependencies = with py; [
      anthropic
      backoff
      numpy
      openai
      opencv4
      pillow
      pyautogui
      pytesseract
      requests
    ];

    # Listed in setup.py but unused by Agent S3 (paddle in particular is
    # a huge, awkward dependency)
    pythonRemoveDeps = [
      "pandas"
      "fastapi"
      "uvicorn"
      "paddleocr"
      "paddlepaddle"
      "together"
      "scikit-learn"
      "websockets"
      "tiktoken"
      "selenium"
      "toml"
      "google-genai"
      "opencv-python"
    ];

    # Tesseract for OCR grounding, zenity for its dialogs, scrot as a
    # screenshot fallback for pyautogui
    makeWrapperArgs = [
      "--prefix"
      "PATH"
      ":"
      (lib.makeBinPath [
        pkgs.tesseract
        pkgs.zenity
        pkgs.scrot
      ])
    ];

    pythonImportsCheck = [ "gui_agents.s3" ];
    doCheck = false; # tests need a display and model endpoints

    meta = {
      description = "Agent S3: an open agentic framework that uses computers like a human";
      homepage = "https://github.com/simular-ai/Agent-S";
      license = lib.licenses.asl20;
      mainProgram = "agent_s";
    };
  };

  keyArg =
    flag: file:
    lib.optionalString (file != null) ''
      args+=(${flag} "$(< ${lib.escapeShellArg file})")
    '';

  baseArgs = [
    "--provider"
    cfg.main.provider
    "--model"
    (toString cfg.main.model)
    "--ground_provider"
    cfg.grounding.provider
    "--ground_url"
    cfg.grounding.url
    "--ground_model"
    cfg.grounding.model
    "--grounding_width"
    (toString cfg.grounding.width)
    "--grounding_height"
    (toString cfg.grounding.height)
    "--max_trajectory_length"
    (toString cfg.maxTrajectoryLength)
  ]
  ++ lib.optionals (cfg.main.url != null) [
    "--model_url"
    cfg.main.url
  ]
  ++ lib.optionals (cfg.main.temperature != null) [
    "--model_temperature"
    (toString cfg.main.temperature)
  ]
  ++ lib.optional cfg.localCodeExecution "--enable_local_env"
  ++ cfg.extraArgs;

  # Upstream writes logs to ./logs, so run from a state directory. API keys
  # are read at run time so they stay out of the Nix store. Flags given on
  # the command line come last and win.
  wrapper = pkgs.writeShellScriptBin "agent_s" ''
    set -euo pipefail
    log_dir="${cfg.logDir}"
    mkdir -p "$log_dir"
    cd "$log_dir"
    args=(${lib.escapeShellArgs baseArgs})
    ${keyArg "--model_api_key" cfg.main.apiKeyFile}
    ${keyArg "--ground_api_key" cfg.grounding.apiKeyFile}
    exec ${lib.getExe gui-agents} "''${args[@]}" "$@"
  '';
in
{
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.main.model != null;
        message = "workstation.ai.agentS.main.model must be set to a vision-capable model, e.g. one loaded in LM Studio.";
      }
    ];

    warnings = lib.optional cfg.localCodeExecution ''
      workstation.ai.agentS.localCodeExecution is on: Agent S will run model-written Python and Bash on this machine without asking.
    '';

    environment.systemPackages = [
      wrapper
      (pkgs.runCommand "agent-s-alias" { } ''
        mkdir -p $out/bin
        ln -s ${wrapper}/bin/agent_s $out/bin/agent-s
      '')
    ];
  };
}
