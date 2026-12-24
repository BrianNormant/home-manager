{
lib,
google-chrome,
makeWrapper,
makeDesktopItem,
symlinkJoin,
}: let
	version = google-chrome.version;
	desktopItem = makeDesktopItem {
		name = "chrome-webxr";
		desktopName = "Chrome WebXR";
		genericName = "Web Browser";
		comment = "Google Chrome with WebXR over OpenXR";
		exec = "chrome-webxr %U";
		icon = "google-chrome";
		categories = [ "Network" "WebBrowser" ];
	};
in
symlinkJoin {
	name = "chrome-webxr-${version}";
	paths = [ google-chrome desktopItem ];
	nativeBuildInputs = [ makeWrapper ];
	# The OpenXR WebXR backend is compiled into official Chrome builds but
	# feature-gated; the runtime is discovered via
	# ~/.config/openxr/1/active_runtime.json (Monado on this machine).
	postBuild = ''
		makeWrapper ${google-chrome}/bin/google-chrome-stable $out/bin/chrome-webxr \
			--add-flags "--enable-features=OpenXR"
	'';
	meta = {
		description = "Google Chrome with WebXR over OpenXR";
		homepage = "https://www.google.com/chrome/";
		license = lib.licenses.unfree;
		sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
		platforms = [ "x86_64-linux" ];
		mainProgram = "chrome-webxr";
	};
}