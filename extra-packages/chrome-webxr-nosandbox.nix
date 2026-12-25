{
lib,
google-chrome,
makeWrapper,
makeDesktopItem,
symlinkJoin,
}: let
	version = google-chrome.version;
	desktopItem = makeDesktopItem {
		name = "chrome-webxr-nosandbox";
		desktopName = "Chrome WebXR (no sandbox)";
		genericName = "Web Browser";
		comment = "TEST ONLY: Chrome WebXR over OpenXR, sandbox disabled";
		exec = "chrome-webxr-nosandbox %U";
		icon = "google-chrome";
		categories = [ "Network" "WebBrowser" ];
	};
in
symlinkJoin {
	name = "chrome-webxr-nosandbox-${version}";
	paths = [ google-chrome desktopItem ];
	nativeBuildInputs = [ makeWrapper ];
	# Throwaway test twin of chrome-webxr. Chromium only began brokering NixOS
	# Vulkan driver paths (/run/opengl-driver + /nix/store) into the sandboxed
	# XR device service in M160 (CL 8768720); on Chrome 159 that file broker
	# grants nothing there, so the XR process enumerates zero ICDs and
	# xrCreateVulkanInstanceKHR fails VK_ERROR_INCOMPATIBLE_DRIVER even though
	# the same ICDs resolve fine outside the sandbox. --no-sandbox lifts the
	# broker so the Monado+WebXR pipeline can be confirmed before 160 lands.
	# Disables all sandboxing: test only, drop once nixpkgs carries Chromium
	# >= 160.
	postBuild = ''
		makeWrapper ${google-chrome}/bin/google-chrome-stable $out/bin/chrome-webxr-nosandbox \
			--add-flags "--enable-features=OpenXR --no-sandbox"
	'';
	meta = {
		description = "TEST ONLY: Google Chrome WebXR over OpenXR with the sandbox disabled";
		homepage = "https://www.google.com/chrome/";
		license = lib.licenses.unfree;
		sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
		platforms = [ "x86_64-linux" ];
		mainProgram = "chrome-webxr-nosandbox";
	};
}