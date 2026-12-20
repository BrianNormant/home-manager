{ config, pkgs, hostname, ... }:
let
	inherit (config.services.hermes-agent) hermesHome;
	tmuxWindowTitleHook = "sh ${hermesHome}/agent-hooks/tmux-window-title.sh";
	published = hostname == "BrianNixDesktop";
in {
	programs.hermes-agent.enable = true;
	programs.hermes-agent.desktop.enable = true;
	services.hermes-agent = {
		enable = true;
		gateway.enable = true;
		# version-stamped package from the overlay in flake.nix
		package = pkgs.hermes-agent;
		# the gateway unit PATH holds only hermes, bash, coreutils and git, so the
		# hook needs its own tools here; systemd-run also isolates tool commands
		# from the gateway cgroup.
		extraPackages = with pkgs; [ jq sqlite tmux gnused gnugrep systemd ];
		# web-search-plus ships no provider key; the plugin's free Keenable
		# tier needs an explicit opt-in, and .env is the only channel left
		# because `hermes config set` refuses a home-manager managed install.
		environment.KEENABLE_ALLOW_PUBLIC = "1";
		settings = {
			compression = {
				enabled = true;
			};
			memory = {
				memory_enabled = true;
				user_profile_enabled = true;
			};
			model = {
				default = "Qwen4";
				provider = "LocalNixDesktop";
				base_url = "https://localhost:11434/api/v1";
			};
			hooks_auto_accept = true;
			hooks = {
				on_session_open = [{ command = tmuxWindowTitleHook; }];
				on_session_start = [{ command = tmuxWindowTitleHook; }];
				on_session_end = [{ command = tmuxWindowTitleHook; }];
			};
			# nginx publishes the webapp on hermes.ggkbrian.com; a non-loopback
			# public_url turns the sign-in gate on, so the credentials below are
			# what keeps the listener up
		} // pkgs.lib.optionalAttrs published {
			webapp.public_url = "https://hermes.ggkbrian.com";
		};
		hermesHomeFiles."agent-hooks/tmux-window-title.sh" = ../config/hermes/tmux-window-title.sh;
		environmentFiles = (pkgs.lib.optionals published [
			config.age.secrets."hermes-webapp-auth".path
		]) ++ [
			config.age.secrets."hermes-env".path
		];
	};
}
