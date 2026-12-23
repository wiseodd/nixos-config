{
  inputs,
  config,
  pkgs,
  ...
}:
{
  imports = [ inputs.umbriel.nixosModules.default ];

  programs.umbriel.enable = true;

  xdg.portal = {
    enable = true;

    extraPortals = with pkgs; [
      config.programs.luciole.package
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];

    config.umbriel = {
      default = [
        "umbriel"
        "gnome"
        "gtk"
      ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "umbriel" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "umbriel" ];
      "org.freedesktop.impl.portal.FileChooser" = [
        "luciole"
        "gtk"
      ];
      "org.freedesktop.impl.portal.Settings" = [ "gtk" ];
    };
  };
}
