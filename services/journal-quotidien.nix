{ config, pkgs, lib, ... }:
let
	script = pkgs.writeShellScript "journal-quotidien" (builtins.readFile ../script/journal-quotidien.sh);
	prompt = pkgs.writeText "journal-quotidien-prompt" (builtins.readFile ../config/journal/prompt.md);
	# le générateur (fit.js) cherche chromium via son PATH, l'agent a besoin de node,
	# et rmapi lit ~/.rmapi posé par home.nix
	tools = with pkgs; [ bash coreutils curl gnugrep gnused jq nodejs chromium rmapi libnotify ];
in
{
	systemd.user.services.journal-quotidien = {
		Unit = {
			Description = "Écrire, rendre et envoyer le journal A5 du matin sur la reMarkable";
			After = [ "network-online.target" ];
		};
		Service = {
			Type = "oneshot";
			ExecStart = script;
			Environment = [
				"PATH=${lib.makeBinPath tools}:${config.programs.hermes-agent.package}/bin:/run/current-system/sw/bin"
				"JOURNAL_PROMPT=${prompt}"
			];
			# l'étape de rédaction est plafonnée à 30 min dans le script lui-même
			TimeoutStartSec = "45min";
		};
	};
	systemd.user.timers.journal-quotidien = {
		Timer = {
			OnCalendar = "*-*-* 06:30:00";
			Persistent = true;
			RandomizedDelaySec = "3min";
		};
		Install.WantedBy = [ "timers.target" ];
	};
}
