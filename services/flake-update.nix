{ config, pkgs, ... }:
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
			path = with pkgs; [ nix git coreutils libnotify ];
			Environment = "REPO=${config.home.homeDirectory}/.config/home-manager";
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
