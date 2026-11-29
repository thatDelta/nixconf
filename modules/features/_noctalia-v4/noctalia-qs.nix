{
  lib,
  stdenv,
  fetchFromGitHub,
  nix-update-script,

  pkg-config,
  cmake,
  ninja,
  spirv-tools,
  qt6,
  breakpad,
  jemalloc,
  cli11,
  wayland,
  wayland-protocols,
  wayland-scanner,
  libxcb,
  libdrm,
  libgbm ? null,
  vulkan-headers,
  pipewire,
  pam,
  polkit,
  glib,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "noctalia-qs";
  version = "0.0.12";

  src = fetchFromGitHub {
    owner = "noctalia-dev";
    repo = "noctalia-qs";
    tag = "v${finalAttrs.version}";
    hash = "sha256-79JP2QTdvp1jg7HGxAW+xzhzhLnlKUi8yGXq9nDCeH0=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    spirv-tools
    pkg-config
    qt6.qtwayland
    qt6.wrapQtAppsHook
    wayland-scanner
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtwayland
    qt6.qtsvg
    cli11
    wayland
    wayland-protocols
    libdrm
    libgbm
    vulkan-headers
    breakpad
    jemalloc
    libxcb
    pam
    pipewire
    polkit
    glib
  ];

  # Qt 6.12 rejects Q_DECLARE_OPAQUE_POINTER on QObject types in moc'd properties ("Meta Types must be fully
  # defined"). This dead fork (last release 0.0.12) never fixed it. Only the Hyprland and i3/Sway IPC modules hit it,
  # so those are switched off below (this machine runs niri; noctalia.nix stubs those backends out of the shell).
  # The PipeWire peak/spectrum monitors hit it too; there moc is pointed at qml.hpp, which defines PwNodeIface.
  postPatch = ''
    substituteInPlace src/services/pipewire/peak.hpp \
      --replace-fail 'Q_DECLARE_OPAQUE_POINTER(qs::service::pipewire::PwNodeIface*);' 'Q_MOC_INCLUDE("qml.hpp")'
    substituteInPlace src/services/pipewire/spectrum.hpp \
      --replace-fail '#include "node.hpp"' $'#include "node.hpp"\nQ_MOC_INCLUDE("qml.hpp")'
  '';

  cmakeFlags = [
    (lib.cmakeBool "HYPRLAND" false)
    (lib.cmakeBool "SCREENCOPY_HYPRLAND_TOPLEVEL" false)
    (lib.cmakeBool "I3" false)
    (lib.cmakeFeature "DISTRIBUTOR" "Nixpkgs")
    (lib.cmakeBool "DISTRIBUTOR_DEBUGINFO_AVAILABLE" true)
    (lib.cmakeFeature "INSTALL_QML_PREFIX" qt6.qtbase.qtQmlPrefix)
    (lib.cmakeFeature "GIT_REVISION" "tag-v${finalAttrs.version}")
    (lib.cmakeBool "NIX_STORE_DIR_SKIP_WATCH" true)
    (lib.cmakeFeature "NIX_STORE_DIR" builtins.storeDir)
  ];

  cmakeBuildType = "Release";

  passthru.updateScript = nix-update-script { };

  meta = {
    homepage = "https://github.com/noctalia-dev/noctalia-qs";
    description = "Flexbile QtQuick based desktop shell toolkit";
    license = lib.licenses.lgpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "quickshell";
    maintainers = with lib.maintainers; [ iynaix ];
  };
})
