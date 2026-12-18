{ pkgs, ... }: {
  boot.initrd.luks.devices."luks-530f42cd-dc2d-4716-b479-76a1e7816574".device = "/dev/disk/by-uuid/530f42cd-dc2d-4716-b479-76a1e7816574";

  networking.hostName = "nixos-xps13";

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];

  # Keep an external display usable with the lid shut when docked.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
  };

  # ACPI and USB-C chargers can have different names. Ignore battery updates.
  services.udev.extraRules = ''
    # Disable the built-in touchscreen without affecting the touchpad.
    ACTION=="add", SUBSYSTEM=="input", KERNEL=="input[0-9]*", ATTR{name}=="LXST2024:00 1FD2:5010", ATTR{inhibited}="1"

    ACTION=="add|change|remove", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Mains|USB*|Wireless", RUN+="${pkgs.systemd}/bin/systemctl --no-block restart xps-power-profile.service"
  '';

  # The charger may have been connected or removed during suspend.
  powerManagement.resumeCommands = ''
    ${pkgs.systemd}/bin/systemctl --no-block restart xps-power-profile.service
  '';

  systemd.services.xps-power-profile = {
    description = "Select the XPS power profile for the current power source";
    # The daemon starts after multi-user.target, so select the profile later.
    wantedBy = [ "graphical.target" ];
    after = [ "power-profiles-daemon.service" ];
    wants = [ "power-profiles-daemon.service" ];
    path = [ pkgs.power-profiles-daemon pkgs.systemd ];
    serviceConfig.Type = "oneshot";
    script = ''
      if systemd-ac-power; then
        powerprofilesctl set balanced
      else
        powerprofilesctl set power-saver
      fi
    '';
  };

  services.printing = {
    enable = true;
    # The upstream PPD hardcodes the filter's /nix/store path. CUPS copies the
    # PPD when the printer is added, so a flake update leaves it pointing at a
    # garbage-collected path. Use the bare filter name so CUPS resolves it via
    # its ServerBin, which is stable.
    drivers = [
      (pkgs.cups-toshiba-estudio.overrideAttrs (old: {
        postFixup = (old.postFixup or "") + ''
          for ppd in $(find $out/share/cups/model -type f); do
            if [[ $ppd == *.gz ]]; then
              gunzip -c "$ppd" | sed "s|$out/lib/cups/filter/||g" | gzip -9n > "$ppd.tmp"
            else
              sed "s|$out/lib/cups/filter/||g" "$ppd" > "$ppd.tmp"
            fi
            mv "$ppd.tmp" "$ppd"
          done
        '';
      }))
    ];
  };

  environment.systemPackages = with pkgs; [
    system-config-printer
    libva-utils
    intel-gpu-tools
    powertop
  ];

  environment.etc."samba/smb.conf".text = ''
    [global]
    client min protocol = SMB2
    client max protocol = SMB3
  '';
}
