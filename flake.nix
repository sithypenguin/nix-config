{
  # Required: Description of the flake
  description = "Multi-Host NixOS Configuration";

  # Required: Inputs structure for the flake
  # nixpkgs.url specifies the Nixpkgs version and dependencies to use
  # nixpkgs-unstable.url specifies the unstable branch of Nixpkgs for newer packages
  # home-manager.url specifies the Home Manager flake
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # nvmd/nixos-raspberrypi: supplies a vendor rpi4 kernel that IS on a public
    # binary cache. nixos-hardware's kernel is built from our own nixpkgs pin,
    # which no cache holds, so it has to compile under qemu-user — hours of
    # wall clock for one image.
    #
    # Deliberately NOT `inputs.nixpkgs.follows = "nixpkgs"`: the cache is keyed
    # on this input's own nixpkgs pin. Sharing our pin changes the derivation
    # hash and misses the cache entirely.
    nixos-raspberrypi = {
      url = "github:nvmd/nixos-raspberrypi";
    };

    # Raspberry Pi 4 support. nixpkgs 26.11 removed the linux-rpi kernel
    # series ("linux-rpi series has been removed, please change to use
    # nixos-hardware") and declares no hardware.raspberry-pi option namespace
    # at all, so a Pi host cannot evaluate without this input.
    #
    # `follows` is correct here: nixos-hardware is a module set, not a build
    # dependency, so sharing our nixpkgs pin avoids a second instance.
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pinned to the nixpkgs revision in hermes-agent's own flake.lock.
    # Do NOT add `inputs.nixpkgs.follows = "nixpkgs"`: upstream's
    # `patchelfFixed` overrideAttrs applies a six-hunk patch to patchelf
    # 0.19.2, and nixos-26.11 still ships patchelf 0.15.2, where four of the
    # six hunks fail (`Hunk #1 FAILED at 543`, … `4 out of 6 hunks FAILED`).
    # The build then dies at `hermes-agent-pnpm-deps`. pnpm is no longer the
    # blocker — 26.11's pnpm exposes `override` — but patchelf alone is
    # enough to break the build, so the pin stays.
    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
      inputs.nixpkgs.url = "github:NixOS/nixpkgs/02c087f3fe673c9e317f206a627cb6b910336dbe";
      # Share this repo's Home Manager rather than pulling a second
      # revision: two HM versions in one evaluation is a latent
      # inconsistency, and nothing here uses hermes-agent's HM module.
      inputs.home-manager.follows = "home-manager";
    };
  };

  # Required: Outputs structure for the flake
  outputs =
    inputs@{
      self,
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      nixos-hardware,
      nixos-raspberrypi,
      hermes-agent,
      ...
    }:

    # let...in block for local variables
    let

      # The build machine. Hosts may declare their own `system`; this is only
      # the default and the platform the flake's own outputs are keyed on.
      system = "x86_64-linux";

      # Creates a package set from unstable nixpkgs with unfree packages
      # allowed. A function of the target system, not a single set: an
      # aarch64 host cannot use an x86_64 package set, and mkHost passes this
      # through specialArgs to every Home Manager module.
      mkPkgsUnstable =
        targetSystem:
        import nixpkgs-unstable {
          system = targetSystem;
          config = {
            allowUnfree = true;
          };
        };

      # Helper function to create NixOS systems for different hosts.
      #
      # `profile` selects the role policy from modules/profiles/ — one of base,
      # graphical, desktop, laptop, server. It is a required argument so the
      # topology of the fleet is readable from this file alone.
      mkHost =
        {
          hostname,
          profile,
          username ? "sithy",
          # Target architecture. Threaded through so an aarch64 board does not
          # require editing this shared block.
          system ? "x86_64-linux",
          extraModules ? [ ],
        }:

        let
          pkgs-unstable = mkPkgsUnstable system;
        in

        # nixpkgs.lib.nixosSystem is provided by NixOS
        nixpkgs.lib.nixosSystem {
          inherit system;

          # List of NixOS Modules that make up the system configuration
          modules = [
            ./configuration.nix # Main system configuration. Applied to all systems that are made this way
            ./modules/profiles/${profile}.nix # Role policy, selected here
            ./hosts/${hostname} # Host-specific configuration found in ./hosts/${hostname}

            # Home Manager integration for user-specific configuration
            home-manager.nixosModules.home-manager
            ({ config, ... }: {
              home-manager.useUserPackages = true;
              # Share the system package set instead of building a second
              # instance: HM then inherits nixpkgs.config from sysConfig.nix,
              # so home.nix no longer needs its own allowUnfree.
              home-manager.useGlobalPkgs = true;
              home-manager.backupFileExtension = "backup";
              home-manager.users.${username} = import ./users/${username}/home.nix;
              home-manager.extraSpecialArgs = {
                inherit pkgs-unstable hostname;
                mySystem = config.mySystem; # now in scope
                # Hermes CLI package (same upstream commit as the gateway), so
                # modules/packages/base/hermes-cli.nix stays attribute-agnostic.
                hermesAgentCli = hermes-agent.packages.${system}.default;
              };
            })

            # Tie the account name to the same `username` argument, so
            # mkHost { username = "alice"; } creates `alice` rather than
            # leaving users/users.nix pointing at a different account.
            { mySystem.primaryUser = username; }
          ]
          ++ extraModules; # Appends any additional modules passed to mkHost

          # Pass extra arguments to all NixOS modules
          specialArgs = {
            # nixos-raspberrypi is passed by name, not only through `inputs`:
            # its board and sd-image modules take it as a module argument, and
            # reading it out of `inputs` inside `imports` is infinite recursion.
            inherit inputs pkgs-unstable nixos-raspberrypi;
          };
        };
    in
    # Return the flake outputs
    {
      # Define available NixOS system configurations
      nixosConfigurations = {
        sithy-one = mkHost {
          hostname = "sithy-one";
          profile = "laptop";
        };
        sithy-top = mkHost {
          hostname = "sithy-top";
          profile = "desktop";
        };
        nix-pi-dev = mkHost {
          hostname = "nix-pi-dev";
          profile = "server";
          system = "aarch64-linux";
          extraModules = [
            # Raspberry Pi 4 board profile from nvmd/nixos-raspberrypi: vendor
            # rpi4 kernel, config.txt renderer, firmware handling. Chosen over
            # nixos-hardware because its kernel outputs are on a public binary
            # cache, so the image does not have to compile under qemu-user.
            nixos-raspberrypi.nixosModules.raspberry-pi-4.base

            # The board profile sets boot.kernelPackages = pkgs.linuxPackages_rpi4,
            # which only exists once these overlays are applied to the main
            # package set. nixosModules.nixpkgs-rpi is not used: it exposes the
            # same overlays under pkgs.rpi instead of merging them, so the board
            # profile's reference still resolves to nixpkgs' removed linux_rpi4
            # and throws "linux-rpi series has been removed".
            ({ ... }: {
              nixpkgs.overlays = [
                nixos-raspberrypi.overlays.bootloader
                nixos-raspberrypi.overlays.pkgs
                nixos-raspberrypi.overlays.vendor-pkgs
                nixos-raspberrypi.overlays.vendor-firmware
                nixos-raspberrypi.overlays.vendor-kernel
                nixos-raspberrypi.overlays.kernel-and-firmware
              ];
            })
          ];
        };
        # Add more hosts easily — one line per machine:
        # sithy-two = mkHost { hostname = "sithy-two"; profile = "desktop"; };
        # srv-a     = mkHost { hostname = "srv-a";     profile = "server"; };
        # other     = mkHost { hostname = "other";     profile = "desktop"; username = "differentuser"; };
      };

      # `nix fmt` — one formatter for every .nix file in the tree.
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;

      # `nix develop` — a shell with the tools needed to edit this repo.
      devShells.${system}.default = nixpkgs.legacyPackages.${system}.mkShell {
        packages = with nixpkgs.legacyPackages.${system}; [
          nixfmt
          nil
          nixd
        ];
      };

      # `nix flake check` runs these. They encode the properties the profile
      # layering is supposed to guarantee, so a future edit that breaks one
      # fails the check instead of being noticed later.
      checks.${system} =
        let
          inherit (nixpkgs) lib;
          pkgs' = nixpkgs.legacyPackages.${system};
          # Read the user from the host's own evaluated config rather than
          # hardcoding a name: hosts may run different accounts (a server per
          # role), and a hardcoded name fails with "attribute 'sithy' missing"
          # the moment one does.
          hostPackages =
            host:
            let
              cfg = self.nixosConfigurations.${host}.config;
              users = builtins.attrNames cfg.home-manager.users;
            in
            if users == [ ] then [ ] else cfg.home-manager.users.${builtins.head users}.home.packages;
          guiPrefixes = [
            "firefox"
            "chromium"
            "vscode"
            "discord"
            "steam"
            "spotify"
            "libreoffice"
          ];
          guiOn =
            host: builtins.filter (p: lib.any (g: lib.hasPrefix g p.name) guiPrefixes) (hostPackages host);

          # Every host whose profile is server.nix must carry zero GUI packages.
          serverHosts = builtins.filter (
            h: (self.nixosConfigurations.${h}.config.mySystem.environment or null) == null
          ) (builtins.attrNames self.nixosConfigurations);
          offenders = builtins.concatMap (h: map (p: "${h}: ${p.name}") (guiOn h)) serverHosts;
        in
        {
          server-profile-is-headless = pkgs'.runCommand "check-server-headless" { } (
            if offenders == [ ] then
              ''echo "ok: ${toString (builtins.length serverHosts)} headless host(s), no GUI packages" > $out''
            else
              ''echo "GUI packages on headless hosts: ${lib.concatStringsSep ", " offenders}" >&2; exit 1''
          );
        };

    };
}
