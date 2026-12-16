{ config, pkgs, lib, ... }:
let
	script = pkgs.writeShellScript "home-manager-flake-update" (builtins.readFile ../script/flake-update.sh);
in
{
	systemd.user.services.flake-update = {
		Unit = {
			Description = "Update the home-manager flake, build the generation, commit and tag it";
			After = [ "network-online.target" ];
		};
		Service = {
			Type = "oneshot";
			ExecStart = script;
			Environment = [
				"REPO=${config.home.homeDirectory}/.config/home-manager"
				"PATH=${lib.makeBinPath (with pkgs; [ nix git coreutils libnotify ])}:/run/current-system/sw/bin"
			];
		};
	};
	systemd.user.timers.flake-update = {
		Timer = {
			OnCalendar = "Mon 10:00";
			Persistent = true;
		};
		Install.WantedBy = [ "timers.target" ];
	};
}
