{
  description = "Aurora Minimal on Apple Silicon with Niri and Home Manager";

  inputs = {
    aurora.url = "github:aurora-silicon/nixos-aurora/channel-testing";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "aurora/nixpkgs";
    };

    # Import only the two installer declarations, never the whole directory.
    machine = {
      url = "file+file:///etc/nixos/machine.nix";
      flake = false;
    };
    owner = {
      url = "file+file:///etc/nixos/owner.nix";
      flake = false;
    };
  };

  outputs = { aurora, home-manager, machine, owner, ... }:
    let
      inherit (aurora.inputs) apple-silicon nixpkgs;
      inherit (nixpkgs) lib;
      ownerModule = import owner.outPath;

      # Read the first-boot declaration before Home Manager contributes users.
      # Looking up the login in the final users.users here would be recursive.
      profile = { config, pkgs, ... }@args:
        let
          declared = if builtins.isFunction ownerModule then ownerModule args else ownerModule;
          users = (declared.config or declared).users.users or {};
          logins = builtins.attrNames (lib.filterAttrs (_: user: user.isNormalUser or false) users);
          login =
            if builtins.length logins == 1 then builtins.head logins
            else throw "Expected one normal user in Aurora's owner.nix. Set macbook.user explicitly to select the desktop account.";
          home = config.users.users.${config.macbook.user}.home;
        in {
          macbook.user = lib.mkDefault login;
          aurora.update.flake = lib.mkDefault "${home}/jnixos#aurora";
        };

      # Keep the modules, overlays and registry from Aurora's installed flake.
      system = lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          apple-silicon.nixosModules.default
          aurora.nixosModules.default
          aurora.nixosModules.image
          aurora.nixosModules.installed
          {
            nixpkgs.overlays = [ apple-silicon.overlays.default aurora.overlays.default ];
            nix.registry.nixpkgs.flake = lib.mkDefault nixpkgs;
          }
          (import machine.outPath)
          ownerModule
          home-manager.nixosModules.home-manager
          ./macbook.nix
          profile
        ];
      };
    in {
      nixosConfigurations = { aurora = system; } // {
        ${system.config.networking.hostName} = system;
      };
    };
}
