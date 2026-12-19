{
  config,
  lib,
  pkgs,
  ...
}:
{
  # Define a user account
  users.users."akristiadi" = {
    isNormalUser = true;
    description = "Agustinus Kristiadi";
    extraGroups = [
      "networkmanager"
      "wheel"
      "libvirtd"
    ]
    ++ lib.optional config.virtualisation.docker.enable "docker";
    shell = pkgs.fish;
    packages = with pkgs; [ ];
  };
}
