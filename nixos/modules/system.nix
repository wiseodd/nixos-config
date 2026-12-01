{
  inputs,
  config,
  pkgs,
  lib,
  ...
}:
{
  # Rustify things
  security.sudo.enable = false;
  security.sudo-rs = {
    enable = true;
    extraConfig = ''
      Defaults rootpw
    '';
  };

  environment.systemPackages = with pkgs; [
    (lib.hiPrio pkgs.uutils-coreutils-noprefix)
    (lib.hiPrio pkgs.uutils-diffutils)
    (lib.hiPrio pkgs.uutils-findutils)
  ];

  # Region things
  time.timeZone = "America/Toronto";
  i18n.defaultLocale = "en_CA.UTF-8";

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  console = {
    keyMap = "us";
    useXkbConfig = false;
    earlySetup = true;
  };

  # Enable launching binaries from ~/.local/bin
  environment.localBinInPath = true;
  programs.nix-ld.enable = true;

  # Global Python: a uv-managed venv at ~/.venv (pip-installable, PyPI wheels
  # work via nix-ld). Create it once with:
  #   uv venv --seed --managed-python --python 3.14 ~/.venv
  environment.sessionVariables.PATH = [
    "$HOME/.venv/bin"
    "$HOME/.cargo/bin"
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = false;
  };

  # SSH keys come from 1Password at the machine. Over SSH, keep the agent
  # forwarded from the client.
  environment.extraInit = ''
    if [ -z "$SSH_CONNECTION" ]; then
      export SSH_AUTH_SOCK="$HOME/.1password/agent.sock"
    fi
  '';

  # GTK settings
  programs.dconf.enable = true;

  # Printing
  services.printing.enable = true;
  programs.system-config-printer.enable = true;

  # Keyring, unlocked by the login password via PAM (greeter and lock screen)
  services.gnome.gnome-keyring.enable = true;
  security.polkit.enable = true;
  security.pam.services = {
    greetd.enableGnomeKeyring = true;
    login.enableGnomeKeyring = true; # For noctalia locker
  };

  # Use root password for sudo
  security.sudo.extraConfig = ''
    Defaults rootpw
  '';

  # SSL certificate location, otherwise things like Python's requests will fail
  environment.etc."ssl/cert.pem".source = "/etc/ssl/certs/ca-bundle.crt";

  services.gvfs.enable = true;
  services.udisks2.enable = true;

  # Configure screensharing
  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # CPU scheduling
  services.scx = {
    enable = true;
    package = pkgs.scx.rustscheds;
    scheduler = "scx_bpfland";
    extraArgs = [ ];
  };
}
