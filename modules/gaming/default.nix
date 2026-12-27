{ inputs, ... }:
{
  imports = [
    inputs.eac-flake.nixosModules.default
    ./options.nix
    ./config.nix
  ];
}
