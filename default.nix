# Entry point for Aurora's owner.nix. The host supplies its own nixpkgs,
# hardware, accounts and update channel. Only Home Manager comes from our lock.
{ user }:
let
  lock = builtins.fromJSON (builtins.readFile ./flake.lock);
  inputs = lock.nodes.${lock.root}.inputs;
  homeManager = builtins.fetchTree lock.nodes.${inputs.home-manager}.locked;
in
{
  imports = [
    "${homeManager}/nixos"
    ./macbook.nix
  ];
  macbook.user = user;
}
