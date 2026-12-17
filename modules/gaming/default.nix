{ inputs, ... }:
{
  imports = [
    inputs.epic-games-launcher.nixosModules.default
    ./options.nix
    ./config.nix
  ];
}
