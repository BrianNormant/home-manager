{ config, lib, pkgs, ... }:

let
	cfg = config.programs.openflow;
in
{
	options.programs.openflow = {
		enable = lib.mkEnableOption "OpenFlow, the offline configurator for the Naya Create keyboard";

		package = lib.mkOption {
			type = lib.types.package;
			default = pkgs.callPackage ../pkgs/openflow.nix { };
			defaultText = lib.literalExpression "pkgs.callPackage ../pkgs/openflow.nix { }";
			description = "The openflow derivation to install.";
		};
	};

	config = lib.mkIf cfg.enable {
		home.packages = [ cfg.package ];

		# udev rules cannot be installed from home-manager (they need root);
		# the package ships them under lib/udev/rules.d/70-openflow.rules and
		# the system side (nixos-config) installs the same file via
		# services.udev.packages.
	};
}