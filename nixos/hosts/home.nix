{
  lib,
  pkgs,
  config,
  ...
}:
let
  homeWifi = "9cf1a156-dd87-4011-a9ac-9832c8c48a33";
  onHomeWifi = pkgs.writeShellScript "on-home-wifi" ''
    ${pkgs.networkmanager}/bin/nmcli -t -f UUID,DEVICE connection show --active |
      ${pkgs.gnugrep}/bin/grep -Fxq '${homeWifi}:wlp2s0'
  '';
in
{
  virtualisation.docker = {
    enable = lib.mkForce false;
    rootless = {
      enable = true;
      setSocketVariable = true;
      daemon.settings = config.virtualisation.docker.daemon.settings;
    };
  };

  boot.initrd.luks.devices."luks-bcf1c770-4fc1-4c9b-8fde-4cd7b9c6ccba".device =
    "/dev/disk/by-uuid/bcf1c770-4fc1-4c9b-8fde-4cd7b9c6ccba";

  networking.hostName = "nixos-home";

  # Allow Cryptomator to use -oallow_root for Samba path resolution.
  programs.fuse.userAllowOther = true;

  services.samba = {
    enable = true;
    nmbd.enable = false;
    winbindd.enable = false;
    openFirewall = false;
    settings = {
      global = {
        interfaces = "127.0.0.1 192.168.100.0/24";
        "bind interfaces only" = "yes";
        "hosts allow" = "127.0.0.1 192.168.100.0/24";
        "hosts deny" = "ALL";
        "smb ports" = "445";
        "server min protocol" = "SMB3_00";
        "server smb encrypt" = "required";
        "server signing" = "mandatory";
        "restrict anonymous" = "2";
        "map to guest" = "Never";
        "load printers" = "no";
        "disable spoolss" = "yes";
      };
      Private-HDD = {
        path = "/home/akristiadi/.local/share/Cryptomator/mnt/HDD-Private/Videos";
        "valid users" = "akristiadi";
        "read only" = "yes";
        "guest ok" = "no";
        "follow symlinks" = "no";
      };
    };
  };

  services.avahi = {
    enable = true;
    # Samba's LAN allowlist only accepts IPv4 clients.
    settings.server.use-ipv6 = false;
    settings.publish.publish-aaaa-on-ipv4 = false;
    extraServiceFiles.smb = ''
      <?xml version="1.0" standalone="no"?>
      <!DOCTYPE service-group SYSTEM "avahi-service.dtd">
      <service-group>
        <name replace-wildcards="yes">%h</name>
        <service>
          <type>_smb._tcp</type>
          <port>445</port>
        </service>
      </service-group>
    '';
    settings.server.allow-interfaces = [ "wlp2s0" ];
    openFirewall = false;
    settings.publish.disable-publishing = false;
    settings.publish.publish-addresses = true;
  };
  # Check the actual Wi-Fi profile even when another network uses the same subnet.
  systemd.services.samba-smbd.serviceConfig.ExecCondition = "${onHomeWifi}";
  networking.networkmanager.dispatcherScripts = [
    {
      source = pkgs.writeShellScript "home-smb" ''
        case "$1:$2" in
          wlp2s0:up)
            if ${onHomeWifi}; then
              exec ${pkgs.systemd}/bin/systemctl --no-block restart samba-smbd.service
            fi
            ;;
          wlp2s0:dhcp4-change)
            if ${onHomeWifi}; then
              exec ${pkgs.systemd}/bin/systemctl --no-block reload-or-restart samba-smbd.service
            fi
            ;;
          wlp2s0:down) ;;
          *) exit 0 ;;
        esac
        exec ${pkgs.systemd}/bin/systemctl --no-block stop samba-smbd.service
      '';
    }
  ];

  networking.firewall = {
    trustedInterfaces = lib.mkForce [ "lo" ];
    interfaces.tailscale0.allowedTCPPorts = [
      22
      443
    ];
    extraCommands = ''
      iptables -w -A nixos-fw -i wlp2s0 -s 192.168.100.0/24 -p tcp --dport 445 -j nixos-fw-accept
      iptables -w -A nixos-fw -i wlp2s0 -s 192.168.100.0/24 -p udp --dport 5353 -j nixos-fw-accept

      # tailscaled can accept packets before the normal filter INPUT chain.
      for fw in iptables ip6tables; do
        "$fw" -w -t mangle -N home-tail-in 2>/dev/null || "$fw" -w -t mangle -F home-tail-in
        "$fw" -w -t mangle -A home-tail-in -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
        "$fw" -w -t mangle -A home-tail-in -p tcp -m multiport --dports 22,443 -j RETURN
        "$fw" -w -t mangle -A home-tail-in -p tcp -j DROP
        "$fw" -w -t mangle -A home-tail-in -p udp -j DROP
        "$fw" -w -t mangle -C INPUT -i tailscale0 -j home-tail-in 2>/dev/null ||
          "$fw" -w -t mangle -I INPUT -i tailscale0 -j home-tail-in
      done
    '';
    extraStopCommands = ''
      for fw in iptables ip6tables; do
        "$fw" -w -t mangle -D INPUT -i tailscale0 -j home-tail-in 2>/dev/null || true
        "$fw" -w -t mangle -F home-tail-in 2>/dev/null || true
        "$fw" -w -t mangle -X home-tail-in 2>/dev/null || true
      done
    '';
  };
}
