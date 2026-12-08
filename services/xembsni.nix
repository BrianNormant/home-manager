{pkgs, lib, ...}:
let
	xembsni = pkgs.rustPlatform.buildRustPackage rec {
		pname = "xembsni";
		version = "1501eb5";

		src = pkgs.fetchFromGitHub {
			owner = "jmylchreest";
			repo = pname;
			rev = version;
			hash = "sha256-X0NI2v9fz5leFDRaUoClAevT2wDvFzgg5MFnI6e33BE=";
		};

		cargoHash = "sha256-Gal2PriDqWY/PKGku/2Yas0IKnHw/J4/5IJuhTihUr4=";
	};
in
{
	systemd.user.services = {
		xembsni = {
			Unit = {
				Description = "xembsni";
				After = ["graphical-session.target"];
			};
			Service = {
				Type = "simple";
				ExecStart = "${xembsni}/bin/xembsni";
				Restart = "always";
			};
			Install.WantedBy = ["graphical-session.target"];
		};
	};
}
