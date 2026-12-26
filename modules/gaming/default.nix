{
  pkgs,
  host,
  lib,
  config,
  ...
}:
let
  setToChLayout = pkgs.writeShellScriptBin "setToChLayout" "setxkbmap ch";
  setTonotedLayout = pkgs.writeShellScriptBin "setTonotedLayout" "setxkbmap de noted";
in
{
  options.modules.gaming = {
    enable = lib.mkEnableOption "steam and other gaming focused applications";
  };

  config = lib.mkIf config.modules.gaming.enable {
    programs.steam = {
      enable = true;
      package = pkgs.steam.override {
        extraEnv = {
          MANGOHUD = true;
        };
      };
      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
    };

    programs.gamescope.enable = true;

    # Steam Frame related
    boot.kernelPackages = pkgs.linuxPackages_latest;
    boot.extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom=CH
    '';
    boot.kernelPatches = [
      {
        name = "amdgpu-ignore-ctx-privileges";
        patch = pkgs.fetchpatch {
          name = "cap_sys_nice_begone.patch";
          url = "https://github.com/Frogging-Family/community-patches/raw/master/linux61-tkg/cap_sys_nice_begone.mypatch";
          hash = "sha256-Y3a0+x2xvHsfLax/uwycdJf3xLxvVfkfDVqjkxNaYEo=";
        };
      }
    ];
    environment.systemPackages = (with pkgs; [ usbutils ]) ++ (with pkgs; [ iw ]); # for Steam Frame

    home-manager.users.${host.userName} = { ... }: {
      home.packages = with pkgs; [
        heroic
        lutris
        prismlauncher
        setToChLayout
        setTonotedLayout
      ];

      home.file.heroicCatppuccinTheme = {
        enable = true;
        source = pkgs.fetchzip {
          url = "https://github.com/PrismLauncher/Themes/releases/download/2025-06-06_1749223820/Catppuccin-Mocha-theme.zip";
          hash = "sha256-wJCz8NVfxwPpUM+DqeCBrych0DB/9GgDR3psBAE+/pc=";
        };
        target = "./.local/share/PrismLauncher/themes";
      };

      home.file.switchLayoutToCh1 = {
        enable = true;
        source = setToChLayout;
        target = "./.config/switchLayouts/setToChLayout";
      };
      home.file.switchLayoutTonoted1 = {
        enable = true;
        source = setTonotedLayout;
        target = "./.config/switchLayouts/setTonotedLayout";
      };

      wayland.windowManager.sway.extraConfig = ''
        for_window [title="Friends List" class="steam"] move scratchpad; scratchpad show
        for_window [title="Steam Settings" class="steam"] move scratchpad; scratchpad show
      '';
    };
  };
}
