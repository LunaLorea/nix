{
  host,
  pkgs,
  config,
  ...
}:
{
  imports = [
    # Hardware Configuration for this spcific device
    ./hardware-configuration.nix
  ];

  modules = {
    neovim.enable = true;
    server = {
      arr.enable = true;
      attic.enable = true;
      auth.enable = true;
      cloudflared.enable = true;
      immich.enable = true;
      mastodon.enable = true;
      matrix.enable = true;
      monitoring = {
        hub.enable = true;
        agent.enable = true;
      };
      openssh.enable = true;
      searxng.enable = true;
      sftpgo.enable = true;
      thelounge.enable = true;
      vaultwarden.enable = true;
      git = {
        forgejo.enable = true;
        renovate.enable = true;
        runner.enable = true;
      };
      koito.enable = false;
    };
  };

  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  boot = {
    kernelModules = [
      "nvidia"
      "i915"
      "nvidia_modeset"
      "nvidia_uvm"
      "nvidia_drm"
    ];
    kernelParams = [ "nvidia-drm.fbdev=1" ];
  };
  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = false;
    powerManagement.finegrained = false;
    open = false; # see the note above
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };

  services = {
    vsftpd = {
      enable = true;
      writeEnable = true;
      localUsers = true;
      userlistEnable = true;
      userlist = [ "luna" ];
    };
    couchdb = {
      enable = true;
    };
    samba = {
      enable = true;
      openFirewall = true;
      settings = {
        global = {
          "workgroup" = "WORKGROUP";
          "server string" = "myriorama";
          "netbios name" = "myriorama";
          "security" = "user";
          #"use sendfile" = "yes";
          #"max protocol" = "smb2";
          # note: localhost is the ipv6 localhost ::1
          "hosts allow" = "192.168.178. 127.0.0.1 localhost";
          "hosts deny" = "0.0.0.0/0";
          "guest account" = "nobody";
          "map to guest" = "bad user";
        };
        "public" = {
          "path" = "/mnt/pool/media/music";
          "browseable" = "yes";
          "read only" = "yes";
          "guest ok" = "yes";
          "guest account" = "ftp";
          "create mask" = "0644";
          "directory mask" = "0755";
          "force user" = "luna";
          "force group" = "media";
        };
      };
    };
    samba-wsdd = {
      enable = true;
      openFirewall = true;
    };
  };

  environment.systemPackages = with pkgs; [
    kitty
    git
  ];

  # needed for lvm cache
  boot.initrd.kernelModules = [
    "dm-cache-default"
  ];

  home-manager.users.${host.userName} = { ... }: {
    # Modules
    imports = [
    ];
  };
}
