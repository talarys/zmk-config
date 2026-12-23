{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    zmk-nix = {
      url = "github:lilyinstarlight/zmk-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, zmk-nix }: let
    forAllSystems = nixpkgs.lib.genAttrs (nixpkgs.lib.attrNames zmk-nix.packages);
  in {
    packages = forAllSystems (system: rec {
      default = firmware;

      # Dongle (central, with ZMK Studio) + left and right halves
      firmware = zmk-nix.legacyPackages.${system}.buildSplitKeyboard {
        name = "totem";

        src = nixpkgs.lib.sourceFilesBySuffices self [ ".board" ".cmake" ".conf" ".defconfig" ".dts" ".dtsi" ".json" ".keymap" ".overlay" ".shield" ".yml" "_defconfig" ".h" ];

        board = "xiao_ble//zmk";
        shield = "totem_%PART%";
        parts = [ "dongle" "left" "right" ];
        centralPart = "dongle";
        enableZmkStudio = true;

        zephyrDepsHash = "sha256-yHp4QCVQWcoc+UVVWmeeHKETp6kEK9WaL9mhoBgtuCU=";

        meta = {
          description = "Totem ZMK firmware";
          license = nixpkgs.lib.licenses.mit;
          platforms = nixpkgs.lib.platforms.all;
        };
      };

      # Settings reset image, shares the west dependencies of the main firmware
      settings_reset = zmk-nix.legacyPackages.${system}.buildKeyboard {
        name = "settings_reset";
        src = firmware.src or self;
        board = "xiao_ble//zmk";
        shield = "settings_reset";
        westDeps = firmware.westDeps;
        zephyrDepsHash = "";
      };

      flash = zmk-nix.packages.${system}.flash.override { inherit firmware; };
      update = zmk-nix.packages.${system}.update;
    });

    devShells = forAllSystems (system: {
      default = zmk-nix.devShells.${system}.default;
    });
  };
}
