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
    let
      prevPkgs = inputs.nixpkgs-prev.legacyPackages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      packages.myNoctalia = inputs.wrapper-modules.wrappers.noctalia-shell.wrap {
        inherit pkgs;
        # noctalia v4 was removed from nixpkgs (2026-10-22, "use noctalia v5", a beta rewrite). We keep running the
        # exact 4.7.7 build from the nixpkgs this system used before (input nixpkgs-prev). Its Qt can't load the
        # system's newer Mesa ("EGL not available" -> no bar), so it is pointed at the Mesa from that same nixpkgs.
        # Apps started from the launcher are spawned by niri, so these variables don't reach them.
        package = prevPkgs.noctalia-shell;
        env = {
          __EGL_VENDOR_LIBRARY_FILENAMES = "${prevPkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json";
          GBM_BACKENDS_PATH = "${prevPkgs.mesa}/lib/gbm";
          LIBGL_DRIVERS_PATH = "${prevPkgs.mesa}/lib/dri";
        };

        # Settings live in ~/.config/noctalia (writable), so changes made in the settings panel survive reboots
        # and rebuilds. noctalia.json below only SEEDS it: files already there are never overwritten. To reset to
        # noctalia.json, delete ~/.config/noctalia/settings.json and restart the shell.
        outOfStoreConfig = "/home/delta/.config/noctalia";

        settings = (builtins.fromJSON (builtins.readFile ./noctalia.json)).settings;
      };
    };
}
