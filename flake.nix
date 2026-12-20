{
	description = "Home Manager configuration of brian";

	inputs = {
# Specify the source of Home Manager and Nixpkgs.
		nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
		nixpkgs-xr.url = "github:nix-community/nixpkgs-xr";
		home-manager = {
			url = "github:nix-community/home-manager";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		agenix = {
			url = "github:ryantm/agenix";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		nspire-tools.url = "github:BrianNormant/nspire-tools";
		autoeq.url = "github:BrianNormant/autoeq";
		nvim-cat = {
			url = "github:BrianNormant/nvim-cat";
		};
		awww = {
			url = "git+https://codeberg.org/LGFae/awww";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		walker = {
			url = "git+https://github.com/abenz1267/walker";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		vibepanel = {
			url = "github:prankstr/vibepanel";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		hermes-agent = {
			url = "github:NousResearch/hermes-agent";
			# its patchelf patch targets 0.19.2; nixos-unstable now ships 0.15.2
			inputs.nixpkgs.url = "github:NixOS/nixpkgs/02c087f3fe673c9e317f206a627cb6b910336dbe";
		};
	};
	outputs = inputs@{ nixpkgs, home-manager, ... }:
		let
	system = "x86_64-linux";
	pkgs = import nixpkgs {
		inherit system;
		config.allowUnfree = true;
		overlays = [
			(next: prev:
					let callPackage = prev.lib.callPackageWith prev;
					 in with prev.lib;
				builtins.readDir ./extra-packages
				|> mapAttrs' (v: _: nameValuePair
						(removeSuffix ".nix" v)
						(callPackage ./extra-packages/${v} {})
					)
			)
			(next: prev:
					let callPackage = prev.lib.callPackageWith prev;
					 in with prev.lib; {
				vimPlugins = prev.vimPlugins.extend (f': p': with prev.lib;
					builtins.readDir ./extra-nvim-packages
					|> mapAttrs' (v: _: nameValuePair
							(removeSuffix ".nix" v)
							(callPackage ./extra-nvim-packages/${v} {})
						)
				);
			})
			inputs.vibepanel.overlays.default
			inputs.nixpkgs-xr.overlays.default
			inputs.autoeq.overlays.default
			inputs.nvim-cat.overlays.default
			inputs.awww.overlays.default # This is stupid but it makes it able to have 2 of the same
			# wallpaper engine on the niri backdrop (overview) and as regular background
			(f: p: {nspire-tools    = inputs.nspire-tools.packages."${system}".default;})
			# upstream's Nix build stamps version 0.0.0 into install-stamp.json
			# (pyproject.toml ships 0.0.0 and their flake never passes a real
			# one), which fails every plugin's requires_hermes gate; override
			# with the CalVer release the pinned source tree is past
			(f: p: {hermes-agent = inputs.hermes-agent.packages."${system}".default.override {
				version = "2026.9.24";
				distance = 48383;
			};})
			];
	};
	extra-pkgs-modules = pkgs.lib.filter (pkgs.lib.hasSuffix ".nix") (pkgs.lib.filesystem.listFilesRecursive ./extra-programs);
	programs-modules = pkgs.lib.filter (pkgs.lib.hasSuffix ".nix") (pkgs.lib.filesystem.listFilesRecursive ./programs);
	services-modules = pkgs.lib.filter (pkgs.lib.hasSuffix ".nix") (pkgs.lib.filesystem.listFilesRecursive ./services);
	modules = with inputs; [
		(_: {imports = [ inputs.walker.homeManagerModules.default ];})
		(_: {imports = [ inputs.hermes-agent.homeManagerModules.default ];})
		(_: {imports = [ inputs.agenix.homeManagerModules.default ];})
		./home.nix
		./homeconfig.nix
	] ++ programs-modules ++ services-modules ++ extra-pkgs-modules;
	in {
		homeConfigurations."brian@BrianNixDesktop" = home-manager.lib.homeManagerConfiguration {
			inherit pkgs;
			inherit modules;

# Optionally use extraSpecialArgs
# to pass through arguments to home.nix
			extraSpecialArgs = {hostname = "BrianNixDesktop";};
		};
		homeConfigurations."brian@BrianNixLaptop" = home-manager.lib.homeManagerConfiguration {
			inherit pkgs;
			inherit modules;

# Optionally use extraSpecialArgs
# to pass through arguments to home.nix
			extraSpecialArgs = {hostname = "BrianNixLaptop";};
		};
	};
}
