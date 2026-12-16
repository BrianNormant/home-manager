{
	programs.hermes-agent.enable = true;
	services.hermes-agent = {
		enable = true;
		gateway.enable = true;
		settings.memory = {
			memory_enabled = true;
			user_profile_enabled = true;
		};
	};
}
