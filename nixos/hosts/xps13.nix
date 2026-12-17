{ pkgs, ... }: {
  boot.initrd.luks.devices."luks-530f42cd-dc2d-4716-b479-76a1e7816574".device = "/dev/disk/by-uuid/530f42cd-dc2d-4716-b479-76a1e7816574";

  networking.hostName = "nixos-xps13";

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
  ];

  environment.etc."samba/smb.conf".text = ''
    [global]
    client min protocol = SMB2
    client max protocol = SMB3
  '';
}
