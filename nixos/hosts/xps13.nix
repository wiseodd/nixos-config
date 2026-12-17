{ pkgs, ... }: {
  boot.initrd.luks.devices."luks-530f42cd-dc2d-4716-b479-76a1e7816574".device = "/dev/disk/by-uuid/530f42cd-dc2d-4716-b479-76a1e7816574";

  networking.hostName = "nixos-xps13";

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];

  # Apply the profile at boot and whenever the AC adapter changes state.
  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="power_supply", KERNEL=="ADP1", RUN+="${pkgs.systemd}/bin/systemctl --no-block restart xps-power-profile.service"
  '';

  systemd.services.xps-power-profile = {
    description = "Select the XPS power profile for the current power source";
    wantedBy = [ "multi-user.target" ];
    after = [ "power-profiles-daemon.service" ];
    wants = [ "power-profiles-daemon.service" ];
    path = [ pkgs.power-profiles-daemon ];
    serviceConfig.Type = "oneshot";
    script = ''
      if [[ $(< /sys/class/power_supply/ADP1/online) == 1 ]]; then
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
