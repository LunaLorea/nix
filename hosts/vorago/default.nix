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
      monitoring = {
        hub.enable = true;
        agent.enable = true;
      };
    };
  };

  services = {
    couchdb = {
      enable = true;
    };
  };

  environment.systemPackages = with pkgs; [
    kitty
    git
  ];

  home-manager.users.${host.userName} = { ... }: {
    # Modules
    imports = [
    ];
  };
}
