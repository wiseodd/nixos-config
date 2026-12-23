{
  inputs,
  config,
  pkgs,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    neovim
    wget
    stdenv.cc
    gcc
    gnumake
    zlib
    unzip
    stow
    file-roller
    nautilus
    sushi
    loupe
    evince
    wl-clipboard
    vifm
    grim
    slurp
    mako
    zathura
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
    (
      let
        pname = "artcraft-launcher";
        version = "0.21.0";
        src = fetchurl {
          url = "https://github.com/storytold/craft-launcher/releases/download/v${version}/${pname}-${version}-linux-x86_64.AppImage";
          sha256 = "b85d4f58ecfb7c9d9315e474951d47373c4d53f580bd5495d52f9a95c164c0ee";
        };
        contents = appimageTools.extract { inherit pname version src; };
      in
      appimageTools.wrapType2 {
        inherit pname version src;
        extraInstallCommands = ''
          mkdir -p $out/share
          cp -r ${contents}/usr/share/applications $out/share/
          cp -r ${contents}/usr/share/icons $out/share/
        '';
      }
    )
    inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.wlr-utils
    difftastic

    # Shell
    starship

    # Terminal
    ghostty
    foot

    # GTK stuffs
    glib
    dconf
    adwaita-icon-theme
    hicolor-icon-theme
    papirus-icon-theme
    adw-gtk3

    # Browsers
    inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.brave-origin
    firefox
    firefoxpwa

    # Coding
    bubblewrap # Provides bwrap for Codex sandboxing
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.t3code
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.t3code-desktop
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.herdr
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.tuicr

    # CLI tools
    zoxide
    ripgrep
    lazygit
    fzf
    fd
    skim # sk in Arch
    btop
    ast-grep
    yq-go
    gh
    bat
    delta
    tokei
    just
    hyperfine
    jq
    gh-dash

    # Development and language servers
    tree-sitter
    ty
    lua-language-server
    stylua
    ruff
    texlab
    tinymist
    typstyle
    marksman
    eslint
    prettier
    dprint
    tailwindcss-language-server
    typescript-language-server
    yaml-language-server
    taplo
    harper
    shfmt
    nixfmt

    # Languages and runtimes
    lua
    luarocks
    nodejs
    pnpm
    bun
    typescript
    tk
    uv
    go
    rustup

    # Documents and typesetting
    typst
    texliveFull
    pandoc
    pdftk

    # Applications
    cryptomator
    proton-vpn
    megasync
    inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.euro-office-desktopeditors
    vscodium
    (mpv.override {
      scripts = with mpvScripts; [
        uosc
        thumbfast
      ];
    })

    # Webcam
    v4l-utils
    usbmuxd
    libimobiledevice

    # Printing
    samba # Provides smbclient
    cups

    # Virtualization
    qemu_full
    libvirt
    virt-manager
    dnsmasq

    # Utils
    alsa-utils
    pavucontrol
    ddcutil
    flatpak
    udiskie
    seahorse
  ];

  programs.fish.enable = true;

  # Git, with credentials (e.g. Overleaf tokens) saved in gnome-keyring
  programs.git = {
    enable = true;
    package = pkgs.git.override { withLibsecret = true; };
    config.credential.helper = "libsecret";
  };

  programs.firefox = {
    enable = true;
    nativeMessagingHosts.packages = [ pkgs.firefoxpwa ];
  };

  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "akristiadi" ];
  };

  # Let 1Password talk to Brave Origin: install the native-messaging manifest
  # in its profile dir (1Password doesn't know about it)
  environment.etc."1password/brave-origin-native-host.json".text = builtins.toJSON {
    name = "com.1password.1password";
    description = "1Password BrowserSupport";
    path = "/run/wrappers/bin/1Password-BrowserSupport";
    type = "stdio";
    allowed_origins = [
      "chrome-extension://hjlinigoblmkhjejkmbegnoaljkphmgo/"
      "chrome-extension://bkpbhnjcbehoklfkljkkbbmipaphipgl/"
      "chrome-extension://gejiddohjgogedgjnonbofjigllpkmbf/"
      "chrome-extension://khgocmkkpikpnmmkgmdnfckapcdkgfaf/"
      "chrome-extension://aeblfdkhhhdcdjpifhhbdiojplfjncoa/"
      "chrome-extension://dppgmdbiimibapkepcbdbmkaabgiofem/"
    ];
  };
  systemd.user.tmpfiles.rules = [
    "L+ %h/.config/BraveSoftware/Brave-Origin/NativeMessagingHosts/com.1password.1password.json - - - - /etc/1password/brave-origin-native-host.json"
  ];

  # Virtualization
  virtualisation.libvirtd.enable = true;
  virtualisation.libvirtd.qemu.package = pkgs.qemu_full;
  programs.virt-manager.enable = true;

  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      experimental = true;
      default-address-pools = [
        {
          base = "172.30.0.0/16";
          size = 24;
        }
      ];
    };
  };

  # Flatpak apps
  services.flatpak = {
    enable = true;
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };

    packages = [
      "us.zoom.Zoom"
      "com.obsproject.Studio"
      "com.obsproject.Studio.Plugin.DroidCam"
      # "com.github.IsmaelMartinez.teams_for_linux"
      # "com.slack.Slack"
      "org.zotero.Zotero"
      "com.budgetwithbuckets.Buckets"
    ];

    overrides.settings = {
      global = {
        Environment.TZ = "America/Toronto";
        # Let sandboxed apps read the user's fontconfig (sans-serif -> Inter Display)
        Context.filesystems = [ "xdg-config/fontconfig:ro" ];
      };

      "org.zotero.Zotero"."Session Bus Policy"."org.freedesktop.secrets" = "talk";

      "us.zoom.Zoom".Context.filesystems = [
        "/home/akristiadi/.config/zoomus.conf"
      ];

      "com.obsproject.Studio".Context.filesystems = [
        "/run/usbmuxd"
      ];

      "com.github.IsmaelMartinez.teams_for_linux".Environment = {
        XDG_SESSION_TYPE = "wayland";
        ELECTRON_OZONE_PLATFORM_HINT = "wayland";
      };

      "com.slack.Slack".Environment = {
        XDG_SESSION_TYPE = "wayland";
        ELECTRON_OZONE_PLATFORM_HINT = "wayland";
      };

      "com.budgetwithbuckets.Buckets" = {
        Context.sockets = [
          "wayland"
          "x11"
        ];

        Environment = {
          ELECTRON_OZONE_PLATFORM_HINT = "wayland";
        };
      };
    };
  };

  # Default applications
  xdg.mime.enable = true;
  xdg.mime.defaultApplications = {
    "inode/directory" = "dev.noctalia.luciole.desktop";
    "application/pdf" = "evince.desktop";
    "text/html" = "brave-origin.desktop";
    "x-scheme-handler/http" = "brave-origin.desktop";
    "x-scheme-handler/https" = "brave-origin.desktop";
  };
}
