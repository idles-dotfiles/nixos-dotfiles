{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.workstation.ai.openskydive;
  run = cfg.run;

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

  commonArgs = lib.optionals (cfg.display != null) [
    "--display"
    cfg.display
  ];

  runArgs =
    commonArgs
    ++ [
      "--max-seconds"
      (toString run.maxSeconds)
      "--max-steps"
      (toString run.maxSteps)
      "--countdown"
      (toString run.countdown)
      "--idle-stop"
      (toString run.idleStop)
    ]
    ++ lib.optional run.dryRun "--dry-run"
    ++ lib.optional (!run.keyboard) "--no-keyboard"
    ++ lib.optional (!run.humanStop) "--no-human-stop"
    ++ lib.optional run.keepGoing "--keep-going"
    ++ lib.optional run.actionOnly "--action-only"
    ++ lib.optional (!run.trace) "--no-trace"
    ++ lib.optional run.saveFrames "--save-frames"
    ++ lib.optionals (run.runDir != null) [
      "--run-dir"
      run.runDir
    ]
    ++ run.extraArgs;

  # The defaults have to go after the subcommand, so wrapProgram can't add
  # them. Flags given on the command line come later and win.
  wrapper = pkgs.writeShellScriptBin "openskydive" ''
    export OPENSKYDIVE_MOTOR_URL="''${OPENSKYDIVE_MOTOR_URL:-${cfg.motorUrl}}"
    real=${lib.getExe openskydive}
    case "''${1:-}" in
      run) shift; exec "$real" run ${lib.escapeShellArgs runArgs} "$@" ;;
      doctor) shift; exec "$real" doctor ${lib.escapeShellArgs commonArgs} "$@" ;;
      *) exec "$real" "$@" ;;
    esac
  '';
in
{
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ wrapper ];
  };
}
