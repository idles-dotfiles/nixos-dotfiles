# Every module declares options under `workstation.*` and does nothing until
# enabled, so hosts can import this whole tree and pick features by option.
{
  imports = [
    ./core
    ./networking
    ./bluetooth
    ./gaming
    ./virtualization
    ./ollama
    ./comfyui
    ./development
    ./additionalUsers/aariz.nix
    ./obs
    ./bitwarden
    ./music
    ./sunshine
    ./epomaker
    ./element
    ./termius
    ./sftp
    ./immich-ml
    ./timeshift
    ./backup
  ];
}
