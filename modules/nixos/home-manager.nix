# Home Manager as a NixOS module: one `nh os switch` builds system and home together.
{ inputs, outputs, ... }:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs outputs; };
    sharedModules = [ inputs.plasma-manager.homeModules.plasma-manager ];
    # Existing dotfiles in the way get renamed instead of failing the switch
    backupFileExtension = "hm-backup";
    users.adam = import ../../home/adam;
  };
}
