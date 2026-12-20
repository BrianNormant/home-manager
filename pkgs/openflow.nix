{
	lib,
	stdenvNoCC,
	fetchurl,
	dpkg,
	autoPatchelfHook,
	makeWrapper,
	makeDesktopItem,
	copyDesktopItems,
	gtk3,
	glib,
	nss,
	nspr,
	atk,
	at-spi2-atk,
	at-spi2-core,
	cups,
	dbus,
	cairo,
	pango,
	expat,
	libxkbcommon,
	libsecret,
	libuuid,
	libnotify,
	alsa-lib,
	mesa,
	libGL,
	systemd,
	libX11,
	libxcomposite,
	libxdamage,
	libxext,
	libxfixes,
	libxrandr,
	libxcb,
	libxscrnsaver,
	libxtst,
	xdg-utils,
}:

let
	version = "0.7.1";

	desktopItem = makeDesktopItem {
		name = "openflow";
		desktopName = "OpenFlow";
		exec = "openflow %U";
		icon = "openflow";
		startupWMClass = "openflow";
		comment = "Configure the Naya Create keyboard offline: key bindings, lighting, modules and macros.";
		categories = [ "Utility" ];
	};

	# Runtime libraries of the Electron shell and the PyInstaller backend,
	# taken from the .deb's Depends; autoPatchelfHook wires them into the
	# binaries' RUNPATH. stdenv's libc/libgcc come from autoPatchelf itself.
	libraries = [
		gtk3
		glib
		nss
		nspr
		atk
		at-spi2-atk
		at-spi2-core
		cups
		dbus
		cairo
		pango
		expat
		libxkbcommon
		libsecret
		libuuid
		libnotify
		alsa-lib
		mesa
		# libglvnd: the app dlopens libGL.so.1 at runtime; the wrapper puts its
		# lib dir on LD_LIBRARY_PATH (autoPatchelf only wires NEEDED entries).
		libGL
		systemd
		libX11
		libxcomposite
		libxdamage
		libxext
		libxfixes
		libxrandr
		libxcb
		libxscrnsaver
		libxtst
	];
in
stdenvNoCC.mkDerivation {
	pname = "openflow";
	inherit version;

	src = fetchurl {
		url = "https://github.com/create-collective/openflow/releases/download/openflow-v${version}/OpenFlow-${version}-linux-amd64.deb";
		hash = "sha256-clobrkOJrBCI6PDI63SVPhlnroF+R+ONgA9G3g7GHjM=";
	};

	nativeBuildInputs = [
		dpkg
		autoPatchelfHook
		makeWrapper
		copyDesktopItems
	];

	buildInputs = libraries;

	unpackPhase = ''
		runHook preUnpack
		dpkg-deb -x $src .
		runHook postUnpack
	 '';

	installPhase = ''
		runHook preInstall

		mkdir -p $out/lib $out/bin
		cp -r opt/OpenFlow $out/lib/openflow
		install -Dm644 usr/share/icons/hicolor/1024x1024/apps/openflow.png \
			$out/share/icons/hicolor/1024x1024/apps/openflow.png
		install -Dm644 usr/lib/udev/rules.d/70-openflow.rules \
			$out/lib/udev/rules.d/70-openflow.rules

		# LD_LIBRARY_PATH carries three things: the app directory (the .deb layout
		# loads its bundled libs by name), libglvnd (the app dlopens libGL.so.1 at
		# runtime — autoPatchelf only wires in NEEDED entries, so a dlopen-only lib
		# never lands in the RUNPATH), and /run/opengl-driver/lib (the GL driver
		# path hardware.graphics populates, where libglvnd resolves the vendor EGL).
		# xdg-utils backs the external links (knowledge base, report-a-bug).
		makeWrapper $out/lib/openflow/openflow $out/bin/openflow \
			--prefix LD_LIBRARY_PATH : "$out/lib/openflow:${libGL}/lib:/run/opengl-driver/lib" \
			--prefix PATH : "${xdg-utils}/bin"

		runHook postInstall
	 '';

	desktopItems = [ desktopItem ];

	meta = {
		description = "Offline configurator for the Naya Create keyboard";
	homepage = "https://github.com/create-collective/openflow";
	license = lib.licenses.asl20;
	platforms = [ "x86_64-linux" ];
	mainProgram = "openflow";
	};
}