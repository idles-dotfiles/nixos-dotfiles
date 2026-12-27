{
  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    herdr = {
      url = "github:ogulcancelik/herdr";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    fast = {
      url = "github:maaslalani/fast";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    silicate = {
      url = "github:idle-river/silicate";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    clonee = {
      url = "github:idle-river/clonee";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "github:AlvaroParker/helium-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sonora = {
      # No nixpkgs follows: sonora's own pin is what sonora.cachix.org builds,
      # so following ours would force a local Rust build on every update.
      url = "github:sonorahq/sonora";
    };

    vice = {
      url = "github:eklonofficial/Vice";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-desktop = {
      url = "github:B-Shinchan/claude-desktop-nixos";
    };

    look = {
      url = "github:kunkka19xx/look";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    eac-flake = {
      # Repo uses SHA-256 git objects, which Nix's git/github fetchers reject;
      # the GitHub tarball endpoint sidesteps that.
      url = "https://github.com/albertbogusz/eac-flake/archive/main.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    openskydive = {
      # No flake upstream; packaged in modules/ai/openskydive.nix
      url = "github:approximatelabs/OpenSkydive";
      flake = false;
    };

    agent-s = {
      # No flake upstream; packaged in modules/ai/agent-s.nix
      url = "github:simular-ai/Agent-S";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      vice,
      look,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
    in
    {
      nixosConfigurations.pc = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/pc/configuration.nix
          vice.nixosModules.default
          home-manager.nixosModules.default
          look.nixosModules.default
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;

              backupFileExtension = "backup";

              users = {
                river = import ./home/river;
              };
            };
          }
        ];
      };
    };
}
