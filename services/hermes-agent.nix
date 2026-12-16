{ config, ... }:
let
	inherit (config.services.hermes-agent) hermesHome;
	tmuxWindowTitleHook = "sh ${hermesHome}/agent-hooks/tmux-window-title.sh";
in {
	programs.hermes-agent.enable = true;
	services.hermes-agent = {
		enable = true;
		gateway.enable = true;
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
