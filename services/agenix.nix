{config, ...}: {
	# The hermes activation script passes these paths to a shell command as
	# plain arguments, so the default "$XDG_RUNTIME_DIR/agenix" would stay
	# unexpanded and never resolve. A path under $HOME is stable across
	# reboots and readable at activation time; it holds no more than
	# ~/.ssh/id_ed25519 already unlocks.
	age.secretsDir = "${config.home.homeDirectory}/.config/agenix/secrets";
	age.secretsMountPoint = "${config.home.homeDirectory}/.config/agenix/generations";
	age.identityPaths = [ "${config.home.homeDirectory}/.ssh/id_ed25519" ];
	age.secrets."hermes-webapp-auth".file = ../secrets/hermes-webapp-auth.age;
	age.secrets."hermes-env".file = ../secrets/hermes-env.age;
}
