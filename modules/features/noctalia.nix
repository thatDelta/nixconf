# =============================================================================
# noctalia  --  the desktop shell (bar, launcher, notifications, lock screen)
# =============================================================================
#
# noctalia is a Quickshell-based desktop shell. It draws the top bar, the app
# launcher, the notification popups, the control centre and the lock screen.
# niri only manages windows; everything else you see on screen is noctalia.
#
# HOW ITS SETTINGS WORK
#   noctalia normally keeps mutable settings in ~/.config/noctalia/settings.json
#   and rewrites that file whenever you change something in its settings panel.
#
#   Here noctalia.json in this directory is the starting point: on first start
#   it is copied to ~/.config/noctalia, and from then on the settings panel
#   edits that copy, so changes persist across reboots and rebuilds.
#
#   TO CHANGE THE BAR:  just use the settings panel.
#   TO SAVE IT IN GIT:  copy ~/.config/noctalia/settings.json over noctalia.json.
#   TO RESET:           delete ~/.config/noctalia/settings.json, restart the shell.
#
# The package is exposed as a flake output (`myNoctalia`) rather than
# installed here, because the profile wraps it once more to inject runtime
# dependencies -- see home/yume/quickshell.nix.
# =============================================================================
{ inputs, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      packages.myNoctalia = inputs.wrapper-modules.wrappers.noctalia-shell.wrap {
        inherit pkgs;
        # noctalia-shell v4 + noctalia-qs were removed from nixpkgs (2026-10-22, "use noctalia v5"). Their recipes
        # are vendored in ./_noctalia-v4 (from nixpkgs 1559d3d) and built against the CURRENT nixpkgs, so Qt/Mesa
        # match the system graphics driver (taking the old nixpkgs' build gave "EGL not available", no bar).
        # noctalia-qs is built without Hyprland/i3 (see _noctalia-v4/noctalia-qs.nix), so their backends, which
        # import those QML modules, are replaced by empty Items; the niri backend is untouched.
        package =
          (pkgs.callPackage ./_noctalia-v4/noctalia-shell.nix {
            noctalia-qs = pkgs.callPackage ./_noctalia-v4/noctalia-qs.nix { };
          }).overrideAttrs
            (o: {
              postPatch = (o.postPatch or "") + ''
                substituteInPlace Services/Compositor/CompositorService.qml \
                  --replace-fail 'HyprlandService {' 'Item {' \
                  --replace-fail 'SwayService {' 'Item {'
                rm Services/Compositor/HyprlandService.qml Services/Compositor/SwayService.qml
              '';
            });

        # Settings live in ~/.config/noctalia (writable), so changes made in the settings panel survive reboots
        # and rebuilds. noctalia.json below only SEEDS it: files already there are never overwritten. To reset to
        # noctalia.json, delete ~/.config/noctalia/settings.json and restart the shell.
        outOfStoreConfig = "/home/delta/.config/noctalia";

        settings = (builtins.fromJSON (builtins.readFile ./noctalia.json)).settings;
      };
    };
}
