# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ pkgs, ... }:

let
  # Screencast chooser for xdg-desktop-portal-wlr: click a window (or empty
  # space on an output to share that whole monitor) instead of picking from a
  # dmenu list. slurp only lets the user click one of the predefined regions
  # and, when regions overlap, picks the smallest one, so windows win over the
  # output they sit on. The printed label is what the portal expects from a
  # "simple" chooser: "Window: <toplevel identifier>" or "Monitor: <name>".
  # Only windows currently visible are offered, so hidden tabs are skipped.
  # The portal service runs with a restricted PATH, so it is referenced by
  # store path from xdg.portal.wlr.settings below.
  screencastChooser =pkgs.writeShellApplication {
    name = "screencast-chooser";
    runtimeInputs = [
      pkgs.slurp
      pkgs.jq
      pkgs.sway
    ];
    text = ''
      cache="$XDG_RUNTIME_DIR/screencast-chooser-last"

      # Chrome starts several portal sessions back to back for one share. Reuse
      # the last answer for any call that follows the previous one within a few
      # seconds, so the user only clicks once per share.
      if [ -f "$cache" ] && [ $(( $(date +%s) - $(stat -c %Y "$cache") )) -lt 5 ]; then
        touch "$cache"
        cat "$cache"
        exit 0
      fi

      choice=$({
        swaymsg -t get_outputs | jq -r '.[] | select(.active) |
          "\(.rect.x),\(.rect.y) \(.rect.width)x\(.rect.height) Monitor: \(.name)"'
        swaymsg -t get_tree | jq -r '.. | objects
          | select(.visible == true and .foreign_toplevel_identifier != null) |
          "\(.rect.x),\(.rect.y) \(.rect.width)x\(.rect.height) Window: \(.foreign_toplevel_identifier)"'
      } | slurp -r -f '%l')

      echo "$choice" | tee "$cache"
    '';
  };
in
{
  # If we are ever switching back from flakes, run the following command to avoid the "nixos-config" not found
  # sudo nixos-rebuild switch -I nixos-config=/etc/nixos/configuration.nix
  # See https://discourse.nixos.org/t/revert-from-flakes-to-channels/46179/11 for details
  imports = [
    # nixos-hardware module is imported via flake.nix
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../einride/modules/nixos
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  # Cap kept generations so the 1 GB ESP doesn't fill up. systemd-initrd images
  # are larger than the old scripted initrds; the installer prunes generations
  # beyond this limit from /boot before copying new ones.
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.initrd.luks.devices."luks-4b08e31d-e21e-43e9-a4d3-e666b0e43fa2".device =
    "/dev/disk/by-uuid/4b08e31d-e21e-43e9-a4d3-e666b0e43fa2";

  # Compressed swap in RAM. The working set regularly exceeds the 30G of RAM
  # and paging back in from the LUKS-encrypted disk partition stalls the whole
  # desktop for seconds; zram absorbs that pressure at memory speed. The disk
  # partition remains as lower-priority (-1) overflow.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    # Uncompressed capacity of the zram device; actual RAM used is only the
    # compressed size (~1/3), so this does not reserve 100% of RAM.
    memoryPercent = 100;
  };
  boot.kernel.sysctl = {
    "vm.swappiness" = 180; # swapping to zram is cheaper than dropping file cache
    "vm.page-cluster" = 0; # no swap readahead; zram is random-access
    "vm.watermark_boost_factor" = 0; # reclaim boost on fragmentation causes stalls
    "vm.watermark_scale_factor" = 125; # start background reclaim earlier
  };

  # Enable rasdaemon in other to try and catch freeze/reboot errors so we can
  # decode BERT records in the future
  hardware.rasdaemon.enable = true;
  hardware.graphics.enable = true;
  hardware.bluetooth.enable = true;

  # In order to use a login manager (which needs to be done at system level),
  # we enable Sway at system level however as per https://nixos.wiki/wiki/Sway#Installation
  # the one configured at user level (through home-manager) is the one that gets used.
  programs.sway.enable = true;

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd sway";
      };
    };
  };

  # Power management
  # Disable KDE default power-profiles daemon as it conflicts with auto-cpufreq
  systemd.services.power-profiles-daemon.enable = false;
  services.auto-cpufreq.enable = true;
  services.thermald.enable = true;

  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Set your time zone.
  time.timeZone = "Europe/Stockholm";

  # The global useDHCP flag is deprecated, therefore explicitly set to false here.
  # Per-interface useDHCP will be mandatory in the future, so this generated config
  # replicates the default behaviour.
  networking.useDHCP = false;
  networking.networkmanager.enable = true;
  networking.interfaces.wlp0s20f3.useDHCP = true;
  networking.hostName = "moya";

  nixpkgs.config.allowUnfree = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Necessary for Chromecast to work with Chrome
  services.avahi = {
    enable = true;
    nssmdns4 = true; # Needed in order for printer local resolution to work
  };

  # Pipewire config
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    alsa.support32Bit = true;
    wireplumber = {
      enable = true;
      extraConfig = {
        "monitor.bluez.properties" = {
          "bluez5.enable-sbc-xq" = true;
          "bluez5.enable-msbc" = true;
          "bluez5.enable-hw-volume" = true;
          "bluez5.roles" = [
            "hsp_hs"
            "hsp_ag"
            "hfp_hf"
            "hfp_ag"
          ];
          "bluez5.auto-connect" = [
            "hsp_hs"
            "hsp_ag"
            "hfp_hf"
            "hfp_ag"
          ];
          "device.profile" = "headset-head-uni";
        };
      };
    };
  };

  # Gnome keyring
  services.gnome.gnome-keyring = {
    enable = true;
  };

  # Allow swaylock to unlock the computer for us
  security.pam.services.swaylock = { };

  # Polkit is needed to configure Sway through home-manager
  security.polkit.enable = true;

  # Enable xdg-desktop-portal-wlr for screen sharing
  # to work in Wayland with Sway
  xdg = {
    portal = {
      wlr = {
        enable = true;
        settings.screencast = {
          chooser_type = "simple";
          chooser_cmd = "${screencastChooser}/bin/screencast-chooser";
        };
      };
      # config.sway.default = "wlr";
      # gtkUsePortal = true;
    };
  };

  programs.wireshark = {
    enable = true;
  };

  # Control screen brightness. programs.light was removed in 26.05; brightnessctl
  # ships udev rules that grant the "video" group write access to the backlight,
  # so no setuid wrapper or sudo is needed (see Sway keybinds).
  services.udev.packages = [ pkgs.brightnessctl ];

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "sv-latin1";
  };

  users.users.alethenorio = {
    isNormalUser = true;
    home = "/home/alethenorio";
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
      "wireshark"
      "dialout"
      "plugdev"
      "adbusers"
      "video" # brightnessctl backlight control (replaces programs.light)
    ];
  };

  security.sudo.extraRules = [
    {
      users = [ "alethenorio" ];
      commands = [
        {
          command = "/run/current-system/sw/bin/ls";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  services.udisks2.enable = true;

  services.xserver.videoDrivers = [
    # "displaylink" # This does not build because evdi is marked as marked as broken
    "modesetting"
  ];

  services.fwupd.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    brightnessctl
    exfat
    gparted
    jwt-cli
    killall
    wget
  ];

  environment.variables = {
    EDITOR = "vim";
  };

  # environment.sessionVariables = { };

  # environment.enableDebugInfo = true;

  # Enable docker
  virtualisation.docker.enable = true;
  virtualisation.docker.package = pkgs.docker_29;
  virtualisation.libvirtd.enable = true;

  # Enable ARM emulation through QEMU
  # For running docker images on X86 you also need to run this locally
  # docker run --rm --privileged multiarch/qemu-user-static --reset -p yes
  boot.binfmt.emulatedSystems = [
    "armv7l-linux"
    "aarch64-linux"
  ];

  # Support running non-nix binaries.
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    # Add any missing dynamic libraries for unpackaged programs
    # here, NOT in environment.systemPackages
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  programs.ssh.extraConfig = ''
    Host *
      ServerAliveInterval 30
      ServerAliveCountMax 3
  '';

  programs.dconf.enable = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?

}
