{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.server.koito;
in
{
  options.modules.server.koito = {
    enable = lib.mkEnableOption "koito and multi-scrobbler";
  };
  config = lib.mkIf cfg.enable {
    networking.firewall = {
      allowedUDPPorts = [
        9078
        4110
      ];
    };
    services = {
      koito = {
        enable = true;
        openFirewall = true;
        environment.KOITO_BIND_ADDR = "0.0.0.0";
      };
      nginx = {
        enable = true;

        # Use recommended settings
        recommendedGzipSettings = true;
        recommendedOptimisation = true;
        recommendedProxySettings = true;
        recommendedTlsSettings = true;

        # other Nginx options
        virtualHosts."fm.lorea.dev" = {
          enableACME = true;
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:4110$request_uri";
            extraConfig =
              "proxy_set_header Connection \"upgrade\";"
              + "proxy_set_header Upgrade $http_upgrade;"
              + "proxy_set_header X-Forwarded-For $remote_addr;"
              + "proxy_set_header X-Forwarded-Proto $scheme;";
          };
        };
      };
    };

    systemd.services.multi-scrobbler = {
      enable = true;

      after = [
        "network-online.target"
        "koito.service"
        "jellyfin.service"
      ];
      wants = [
        "network-online.target"
        "koito.service"
        "jellyfin.service"
      ];
      wantedBy = [ "multi-user.target" ];

      description = "multi-scrobbler";
      documentation = [ "https://github.com/foxxmd/multi-scrobbler?ref=blog.kastanis.gr" ];
      environment = {
        JELLYFIN_ID = "myriorama";
        JELLYFIN_USER = "Luna";
        JELLYFIN_URL = "https://jellyfin.wuffli.art";
        KOITO_ID = "myriorama";
        KOITO_URL = "127.0.0.1:4110";
        KOITO_USER = "Luna";
      };

      serviceConfig = {
        Type = "simple";
        ExecStart = lib.getExe (pkgs.multi-scrobbler);
        EnvironmentFile = [
          "/run/secrets/hosts/myriorama/koito/secrets"
          "/run/secrets/hosts/myriorama/koito/secrets"
        ];
        Restart = "on-failure";
        ImportCredential = "token:/run/secrets/hosts/myriorama/koito/secrets";
      };

      restartIfChanged = true;
    };

    sops.secrets = {
      "hosts/myriorama/koito/secrets" = { };
    };
  };
}
