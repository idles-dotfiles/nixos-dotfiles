{
  config,
  lib,
  pkgs,
  ...
}:

# Udev rules from Epomaker's web driver (setup-epomaker-all.sh).
# Installed as a 70-* rules file: TAG+="uaccess" must run before
# 73-seat-late.rules, so services.udev.extraRules (99-local.rules) won't work.
let
  devices = [
    "05ac:024f"
    "05ac:0250"
    "0c45:8006"
    "0c45:8007"
    "0c45:8009"
    "0c45:800a"
    "0c45:800b"
    "0c45:8010"
    "0c45:8011"
    "0c45:8012"
    "0c45:8092"
    "0c45:8100"
    "0c45:fefa"
    "0c45:fefe"
    "1919:1919"
    "2e3c:c365"
    "2e3c:c366"
    "2e3c:c367"
    "2e3c:c368"
    "3151:4015"
    "3151:402a"
    "3151:402d"
    "3151:5002"
    "3151:5006"
    "3151:5029"
    "3151:502b"
    "3151:502d"
    "3151:502f"
    "3151:5030"
    "3151:5031"
    "3151:5032"
    "3151:5038"
    "3151:503a"
    "3151:5040"
    "3151:5043"
    "3151:5045"
    "3151:5048"
    "3151:504a"
    "3151:5052"
    "3151:5054"
    "3151:5056"
    "3302:2334"
    "342d:e489"
    "342d:e491"
    "342d:e4c6"
    "342d:e4d2"
    "342d:e506"
    "3554:f515"
    "3554:f517"
    "36b0:304a"
    "36b0:3055"
    "36b0:3066"
    "36b0:306a"
    "36b0:3075"
    "36b0:3081"
    "36b0:30a3"
    "36b0:30aa"
    "36b0:30af"
    "36b0:30b9"
    "36b0:30c4"
    "36b0:30d4"
    "36b0:30df"
    "36b0:3101"
    "36b0:3120"
    "36b0:3128"
    "36b0:313d"
    "36b0:31ac"
    "38b1:341e"
    "38b1:3d1e"
    "39ab:9016"
    "b6a4:4000"
    "b6a4:4001"
  ];

  mkRule =
    id:
    let
      parts = builtins.split ":" id;
      vendor = builtins.elemAt parts 0;
      product = builtins.elemAt parts 2;
    in
    ''SUBSYSTEM=="hidraw", ATTRS{idVendor}=="${vendor}", ATTRS{idProduct}=="${product}", TAG+="uaccess"'';
in
{
  options.workstation.epomaker = {
    enable = lib.mkEnableOption "udev rules for Epomaker's web keyboard driver";
  };

  config = lib.mkIf config.workstation.epomaker.enable {
    services.udev.packages = [
      (pkgs.writeTextDir "lib/udev/rules.d/70-epomaker-all.rules" (
        builtins.concatStringsSep "\n" (map mkRule devices) + "\n"
      ))
    ];
  };
}
