{ inputs, ... }:
{
  imports = [
    inputs.epic-games-launcher.nixosModules.default
    inputs.eac-flake.nixosModules.default
    ./options.nix
    ./config.nix
  ];
}
