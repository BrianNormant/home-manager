# VR-session companions for monado.service, the socket-activated user unit
# nixos-config defines in desktop-config/vr.nix (desktop host only). Monado
# exits once no XR client talks to it, so its lifetime is exactly one VR
# session; these units ride that lifecycle: pulled in and ordered after
# monado.service when it starts, and stopped with it via PartOf — except the
# Steam trigger, which deliberately has no PartOf and outlives the session.
#
# Session env (WAYLAND_DISPLAY, DBus, XDG_RUNTIME_DIR) is inherited from the
# user manager, which the login path imports it into.
{ pkgs, lib, hostname, ... }:
let
	start-monado-script = pkgs.writeShellScript "start-monado" ''
	if [ ! $(pgrep 'BeyondHID.exe') ]; then
		${pkgs.steam}/bin/steam -applaunch 2467050
	fi
	'';
in
{
	config = lib.mkIf (hostname == "BrianNixDesktop") {
		systemd.user.services = {
			wayvr = {
				Unit = {
					Description = "WayVR desktop overlay in the HMD";
					# wayvr mirrors the desktop session (portals, PipeWire,
					# niri), so it also waits for the session target.
					After = [ "monado.service" "graphical-session.target" ];
					Requires = [ "monado.service" ];
					PartOf = [ "monado.service" ];
				};
				Service = {
					ExecStartPre = "${pkgs.coreutils}/bin/sleep 5";
					ExecStart = "${pkgs.wayvr}/bin/wayvr";
				};
				Install = {
					WantedBy = [ "monado.service" ];
				};
			};

			xr-chaperone = {
				Unit = {
					Description = "XR chaperone boundary grid";
					After = [ "monado.service" ];
					Requires = [ "monado.service" ];
					PartOf = [ "monado.service" ];
				};
				Service = {
					# --service-mode runs headless, but only works once the
					# GUI app has been used to configure the chaperone.
					ExecStartPre = "${pkgs.coreutils}/bin/sleep 5";
					ExecStart = "${pkgs.xr-chaperone}/bin/xr-chaperone --service-mode";
				};
				Install = {
					WantedBy = [ "monado.service" ];
				};
			};

			steam-beyond-driver = {
				Unit = {
					Description = "Launch the Bigscreen Beyond driver tool in Steam";
					After = [ "monado.service" ];
					Requires = [ "monado.service" ];
					# No PartOf on purpose: the Steam app is not torn down
					# when the VR session ends. The default 90s start timeout
					# is the intended give-up — a Steam cold start that can't
					# get the tool launched in time gets killed, which is fine.
				};
				Service = {
					Type = "oneshot";
					ExecStartPre = "${pkgs.coreutils}/bin/sleep 5";
					ExecStart = start-monado-script;
				};
				Install = {
					WantedBy = [ "monado.service" ];
				};
			};
		};
	};
}
