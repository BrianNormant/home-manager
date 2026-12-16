{ config, pkgs, ... }:
let
	inherit (config.services.hermes-agent) hermesHome;
	tmuxWindowTitleHook = "sh ${hermesHome}/agent-hooks/tmux-window-title.sh";
in {
	programs.hermes-agent.enable = true;
	services.hermes-agent = {
		enable = true;
		gateway.enable = true;
		# the gateway unit PATH holds only hermes, bash, coreutils and git, so the
		# hook needs its own tools here; systemd-run also isolates tool commands
		# from the gateway cgroup.
		extraPackages = with pkgs; [ jq sqlite tmux gnused gnugrep systemd ];
		settings.memory = {
			memory_enabled = true;
			user_profile_enabled = true;
		};
		hermesHomeFiles."agent-hooks/tmux-window-title.sh" = ../config/hermes/tmux-window-title.sh;
		settings.hooks_auto_accept = true;
		settings.hooks = {
			on_session_open = [{ command = tmuxWindowTitleHook; }];
			on_session_start = [{ command = tmuxWindowTitleHook; }];
			on_session_end = [{ command = tmuxWindowTitleHook; }];
		};
	};
}
