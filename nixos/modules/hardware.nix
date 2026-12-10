{
  config,
  pkgs,
  ...
}:
{
  hardware.graphics.enable = true;
  hardware.bluetooth.enable = true;

  # Logitech receiver udev rules + Solaar (keyboard backlight timeouts, etc.)
  hardware.logitech.wireless.enable = true;
  programs.solaar.enable = true;

  # Power management
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;

  # Firmware updates via LVFS (fwupdmgr refresh && fwupdmgr update)
  services.fwupd.enable = true;
  hardware.i2c.enable = true; # For ddcutil

  # For connecting iPhone/iPad with USB
  services.usbmuxd.enable = true;
}
