{ config, lib, ... }:
let
  cfg = config.modules.server.monitoring;
in
{
  options.modules.server.monitoring = {
    hub.enable = lib.mkEnableOption "web based monitoring hub";
    agent.enable = lib.mkEnableOption "enable monitoring agent";
  };

  config = lib.mkIf (cfg.hub.enable || cfg.agent.enable) {
    networking.firewall = {
      allowedTCPPorts = [ 8091 ];
    };
    services = {
      beszel = {
        hub = lib.mkIf cfg.hub.enable {
          enable = true;
          port = 8091;
          host = "0.0.0.0";
        };
        agent = lib.mkIf cfg.agent.enable {
          enable = true;
          smartmon.enable = true;
          environmentFile = "/run/secrets/hosts/myriorama/beszel/env";
        };
      };
      nginx = {
        enable = true;

        # Use recommended settings
        recommendedGzipSettings = true;
        recommendedOptimisation = true;
        recommendedProxySettings = true;
        recommendedTlsSettings = true;

        # other Nginx options
        virtualHosts."monitor.lorea.dev" = {
          enableACME = true;
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:8091$request_uri";
            extraConfig =
              "proxy_set_header Connection \"upgrade\";"
              + "proxy_set_header Upgrade $http_upgrade;"
              + "proxy_set_header X-Forwarded-For $remote_addr;"
              + "proxy_set_header X-Forwarded-Proto $scheme;";
          };
        };
      };
    };
    sops.secrets = lib.mkIf config.modules.server.auth.enable {
      "hosts/myriorama/beszel/oidc_client_id".owner = "authelia-wuffli";
      "hosts/myriorama/beszel/oidc_client_secret_digest".owner = "authelia-wuffli";
      "hosts/myriorama/beszel/env".owner = "authelia-wuffli";
    };
  };

}
