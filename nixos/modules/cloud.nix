{ pkgs, lib, ... }:
let
  drives = {
    proton-drive = {
      label = "Proton Drive";
      folder = "ProtonDrive";
      remote = "proton";
      backend = "protondrive";
    };
  };

  saveOffline =
    { label, folder, ... }:
    pkgs.writeShellScript "${folder}-save-offline" ''
      set -eu
      export PATH=${
        pkgs.lib.makeBinPath [
          pkgs.coreutils
          pkgs.libnotify
        ]
      }
      umask 077
      trap 'notify-send "${label}" "Copy failed. Check disk space and connection."' ERR
      root="$HOME/${folder}"
      dest="$HOME/${folder}-Offline"
      for item in "$@"; do
        src=$(realpath -e -- "$item")
        if [[ "$src" != "$root/"* ]]; then
          notify-send "${label}" "Select items inside ProtonDrive."
          exit 1
        fi
        target="$dest/''${src#"$root/"}"
        mkdir -p -- "$(dirname -- "$target")"
        tmp=$(mktemp -d "$dest/.download.XXXXXXXX")
        trap 'rm -rf -- "$tmp"' EXIT
        cp -R -- "$src" "$tmp/item"
        mv -T --backup=numbered -- "$tmp/item" "$target"
        rmdir "$tmp"
        trap - EXIT
      done
      notify-send "${label}" "Saved a snapshot in ~/${folder}-Offline."
    '';

  mkMount =
    name:
    drive@{
      label,
      folder,
      remote,
      backend,
      requires ? { },
      options ? [ ],
    }:
    let
      rclone = "${pkgs.rclone}/bin/rclone";
      checkRemotes = pkgs.writeShellScript "check-${name}" (
        "set -eu\n"
        + lib.concatStringsSep "\n" (
          lib.mapAttrsToList (key: type: ''
            ${rclone} listremotes --exact --type ${type} | ${pkgs.gnugrep}/bin/grep -Fxq ${key}:
          '') (requires // { ${remote} = backend; })
        )
      );
    in
    {
      description = "${label} on demand";
      wantedBy = [ "default.target" ];
      unitConfig = {
        ConditionUser = "akristiadi";
        ConditionPathExists = "%h/.config/rclone/rclone.conf";
      };
      preStart = ''
        umask 077
        # A killed rclone can leave a disconnected FUSE mount blocking mkdir.
        mount="$HOME/${folder}"
        if ! error=$(LC_ALL=C stat -- "$mount" 2>&1) &&
          [[ "$error" == *"Transport endpoint is not connected" ]] &&
          ${pkgs.gawk}/bin/awk -v path="$mount" '
            $5 == path && $(NF-2) == "fuse.rclone" && $(NF-1) == "${remote}:" { found = 1 }
            END { exit !found }
          ' /proc/self/mountinfo; then
          /run/wrappers/bin/fusermount3 -uz "$mount"
        fi
        mkdir -p "$HOME/${folder}" "$HOME/.local/share/nautilus/scripts"
        ln -sfn "${saveOffline drive}" "$HOME/.local/share/nautilus/scripts/Save ${label} Copy Offline"
      '';
      serviceConfig = {
        Type = "notify";
        Environment = "PATH=/run/wrappers/bin:${pkgs.coreutils}/bin";
        ExecCondition = "${checkRemotes}";
        ExecStart = lib.concatStringsSep " " (
          [
            rclone
            "mount"
            "${remote}:"
            "%h/${folder}"
            "--vfs-cache-mode=full"
            "--vfs-cache-max-size=10G"
            "--vfs-cache-max-age=24h"
            "--dir-cache-time=1m"
            "--poll-interval=0"
            "--umask=077"
          ]
          ++ options
        );
        ExecStop = "/run/wrappers/bin/fusermount3 -u %h/${folder}";
        Restart = "on-failure";
        RestartSec = "30s";
      };
    };
in
{
  environment.systemPackages = [ pkgs.rclone ];
  systemd.user.services = lib.mapAttrs mkMount drives;
}
