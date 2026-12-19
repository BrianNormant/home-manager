{ config, pkgs, lib, ... }:
let
	script = pkgs.writeShellScript "journal-quotidien" (builtins.readFile ../script/journal-quotidien.sh);
	fetchJson = pkgs.writeText "journal-fetch-json" (builtins.readFile ../script/fetch-json.mjs);
	brief = f: pkgs.writeText "journal-${f}" (builtins.readFile (../config/journal + "/prompt-${f}.md"));
	# le générateur (fit.js) cherche chromium via son PATH, les agents ont besoin de node,
	# rmapi lit ~/.rmapi posé par home.nix, pdftoppm rend les annotations lisibles
	tools = with pkgs; [ bash coreutils gnugrep gnused jq nodejs chromium rmapi poppler-utils libnotify ];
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
				"JOURNAL_FETCH_JSON=${fetchJson}"
				"JOURNAL_PROMPT_AGREG=${brief "agregateur"}"
				"JOURNAL_PROMPT_NOUVELLES=${brief "nouvelles"}"
				"JOURNAL_PROMPT_FINANCE=${brief "finance"}"
				"JOURNAL_PROMPT_SUJET=${brief "sujet"}"
				"JOURNAL_PROMPT_DIRECTEUR=${brief "directeur"}"
			];
			TimeoutStartSec = "75min";  # garde-fou au-dessus de la somme des plafonds d'agents du script (600+1500+600+600+900 = 70 min)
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