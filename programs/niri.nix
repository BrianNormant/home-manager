{hostname, config, lib, pkgs, ...}: {
	home = {
		file = {
			".config/niri/config.kdl".source = ../config/niri/config.kdl;
			".config/script/set-workspace-name.sh" = {
				source = ../script/set-workspace-name.sh;
				executable = true;
			};
		};
	};
	xdg.configFile = {
		"niri".source = ../config/niri;
	};

	programs = {
		swaylock = {
			enable = true;
		};
	};

	services = {
		swayidle = {
			enable = true;
			events = {
				before-sleep = "${pkgs.swaylock-fancy}/bin/swaylock-fancy";
				lock = "${pkgs.swaylock-fancy}/bin/swaylock-fancy";
			};
		};
	};

	home.packages = with pkgs; [
		xwayland-satellite
		awww
		swaylock-fancy
		hyprpicker
		grim

		# fzf based control scripts
		(writeScriptBin "fzf-cmus.sh" (callPackage ../script/fzf-cmus.nix {}) )
		(writeScriptBin "fzf-man.sh"  (callPackage ../script/fzf-man.nix  {}) )
		(writeScriptBin "fzf-niri.sh" (callPackage ../script/fzf-niri.nix {}) )
		(writeScriptBin "fzf-wallpaper.sh" (callPackage ../script/fzf-wallpaper.nix {}) )

		# Isolated nested niri session for GUI work and config experiments. The body keeps
		# its own shebang for the standalone copy under ~/.hermes/scripts; the generated
		# shebang above it wins.
		(writeShellApplication {
			name = "niri-test-session";
			runtimeInputs = with pkgs; [ niri jq coreutils findutils gawk gnused gnugrep dbus ];
			text = builtins.readFile ../script/niri-test-session.sh;
		})
	];
}
