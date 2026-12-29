# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  pkgs,
  pkgs-unstable,
  ...
}:
{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../personal/configs/harkness-asus-maximus/configuration.nix
    ../../modules/nixos/steam-frame
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  # Cap kept generations so the ESP doesn't fill up (systemd-initrd images are
  # larger than the old scripted initrds; the installer prunes beyond this before
  # copying new ones).
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  # The default LTS kernel (6.18) lacks the rtw89_8852cu driver needed by the
  # Steam Frame wireless adapter, which requires kernel 7.2+. Pinned to 7.3
  # because the legacy_580 NVIDIA driver fails to build against 7.4.
  boot.kernelPackages = pkgs.linuxPackages_7_3;

  networking.hostName = "harkness"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  networking.interfaces.eno1.useDHCP = true;

  # Set your time zone.
  time.timeZone = "Europe/Stockholm";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "sv_SE.UTF-8";
    LC_IDENTIFICATION = "sv_SE.UTF-8";
    LC_MEASUREMENT = "sv_SE.UTF-8";
    LC_MONETARY = "sv_SE.UTF-8";
    LC_NAME = "sv_SE.UTF-8";
    LC_NUMERIC = "sv_SE.UTF-8";
    LC_PAPER = "sv_SE.UTF-8";
    LC_TELEPHONE = "sv_SE.UTF-8";
    LC_TIME = "sv_SE.UTF-8";
  };

  # Configure console
  console = {
    keyMap = "sv-latin1";
    # Configure TTY font
    earlySetup = true;
    packages = with pkgs; [ terminus_font ];
    font = "${pkgs.terminus_font}/share/consolefonts/ter-u16n.psf.gz";
  };

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };
  services.desktopManager.plasma6.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "se";
    variant = "";
  };

  # Enable OpenGL
  hardware.graphics = {
    enable = true;
  };

  # Load nvidia driver for Xorg and Wayland
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {

    # Modesetting is required.
    modesetting.enable = true;

    # Use the NVidia open source kernel module (not to be confused with the
    # independent third-party "nouveau" open source driver).
    # Support is limited to the Turing and later architectures. Full list of
    # supported GPUs is at:
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
    # Only available from driver 515.43.04+
    # Currently alpha-quality/buggy, so false is currently the recommended setting.
    open = false;

    # Enable the Nvidia settings menu,
    # accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # This GPU is a GTX 980 (Maxwell). As of NixOS 26.05 the default/production
    # NVIDIA drivers (595+) dropped support for Maxwell and older, so pin the
    # legacy_580 branch (580.x), which still supports it. Note: `open` must stay
    # false — the open kernel module only supports Turing and newer.
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };

  # Load the NVIDIA modules during early boot instead of on demand via udev,
  # so services that probe the GPU once at startup (ollama) can find it.
  boot.kernelModules = [
    "nvidia"
    "nvidia_uvm"
  ];

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  users.groups = {
    tautulli = { };
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.mutableUsers = false;
  users.users = {
    alethenorio = {
      createHome = true;
      isNormalUser = true;
      description = "Alexandre";
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
      hashedPassword = "$6$mZEeKCcpo$41ITgokQpFmMG5f6BQxS628Ne2YJ0aRqmpyyHXjrl9xgXFXc2XOyJlxs2zc5dCEtSXRBWLKHx0UEd4LmLGt0t.";
      packages = [ ];
    };
    tautulli = {
      isNormalUser = true;
      group = "tautulli";
    };
  };

  # Enable automatic login for the user.
  # services.getty.autologinUser = "alethenorio";

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    #  vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    curl
    file
    gh
    git
    neovim
    #    unstable.ollama
    unzip
  ];

  environment.variables = {
    EDITOR = "vim";
  };

  security.pam.loginLimits = [
    {
      domain = "*";
      item = "nofile";
      type = "soft";
      value = "99999";
    }
    {
      domain = "*";
      item = "nofile";
      type = "hard";
      value = "99999";
    }
  ];

  systemd.settings.Manager = {
    DefaultLimitNOFILE = "99999";
  };

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      # Probe clients every 30s so idle sessions aren't dropped by NAT/Wi-Fi power saving,
      # and terminate sessions whose client stopped responding for ~5 minutes.
      ClientAliveInterval = 30;
      ClientAliveCountMax = 10;
    };
  };

  # Enable Plex
  # In order to move the existing installation to a new server you will need to move data from
  # the old server. See https://support.plex.tv/articles/201370363-move-an-install-to-another-system/
  # for more details.
  # When enabling Plex for the first time in a new machine, go to http://<machine_ip>:32400/web
  services.plex = {
    enable = true;
    openFirewall = true;
    extraScanners = [
      (pkgs.fetchFromGitHub {
        owner = "ZeroQI";
        repo = "Absolute-Series-Scanner";
        rev = "4ef18a738c6263a8b96ab6f83ae391d4550b9cc9";
        sha256 = "1lj8n77b7b3pxac4w82rcx8i60l3lxlkzm5jhkljy4apxv8nkdyr";
      })
    ];
    extraPlugins = [
      (pkgs.stdenv.mkDerivation {
        name = "Hama.bundle";
        src = pkgs.fetchFromGitHub {
          owner = "ZeroQI";
          repo = "Hama.bundle";
          rev = "c24f2e336f7891807eacef816d270d973a151826";
          sha256 = "0dlid5n6z4rvvxmvgmv70mdrh7wl0l38i3kxvzksmaj4xdqh3xkl";
        };
        buildPhase = ''
          mkdir -p $out
          cp -r . $out/
        '';
        dontInstall = true;
      })
    ];
    #user = "plex";
  };

  # Enable Tautulli
  services.tautulli = {
    enable = true;
    dataDir = "/var/lib/tautulli";
    configFile = "/var/lib/tautulli/config.ini";
    user = "tautulli";
    group = "tautulli";
  };

  services.tailscale = {
    enable = true;
    useRoutingFeatures = "server";
    extraSetFlags = [
      "--advertise-exit-node"
      "--exit-node-allow-lan-access=true"
      "--advertise-routes=192.168.10.0/24"
    ];
  };

  programs = {
    steam = {
      enable = true;
      remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    };
  };

  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [
    # Tautulli
    8181
  ];

  services.ollama = {
    enable = true;
    # The CUDA build is not in the binary cache, so it is compiled locally,
    # and nixpkgs no longer targets Maxwell (GTX 980). Vulkan is cached and
    # supports this GPU.
    package = pkgs.ollama-vulkan;
  };

  system.stateVersion = "24.05"; # Did you read the comment?
}
