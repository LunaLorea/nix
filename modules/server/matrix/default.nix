{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.server.matrix;
  inherit (lib)
    mkEnableOption
    mkIf
    ;
in
{
  options.modules.server.matrix = {
    enable = mkEnableOption "matrix stack";
  };
  imports = [ ./mautrix-whatsapp.nix ];
  config = mkIf cfg.enable {
    services =
      let
        keyFile = "/run/secrets/hosts/myriorama/matrix/livekit";
      in
      {
        matrix-continuwuity = {
          enable = true;
          #package = pkgs-nightly.matrix-continuwuity;
          settings = {
            global = {
              server_name = "lorea.dev";
              # Listening on localhost by default
              # address and port are handled automatically
              allow_registration = false;
              allow_encryption = true;
              allow_federation = true;
              trusted_servers = [
                "studentchat.ethz.ch"
                "melthecat.dev"
                "0upti.me"
                "erwanleboucher.dev"
                "matrix.org"
              ];
              well_known = {
                client = "https://matrix.lorea.dev";
                server = "matrix.lorea.dev:443";
              };
              matrix_rtc = {
                foci = [
                  {
                    type = "livekit";
                    livekit_service_url = "https://livekit.lorea.dev";
                  }
                ];
              };
              oauth.oidc = {
                discovery_url = "https://auth.wuffli.art";

                client_id = "zc9FL8MioUVM4cqW6DJeMHhhAdk2DJfjKSmKYP1QrEvwZjg9pQOE0PIYBjcFpXG6";
                client_secret_file = "/run/secrets/hosts/myriorama/matrix/client_secret";
              };
            };
          };
        };
        livekit = {

          enable = true;

          openFirewall = true;
          settings.room.auto_create = false;

          inherit keyFile;

        };
        lk-jwt-service = {

          enable = true;
          port = 8123;

          # can be on the same virtualHost as synapse

          livekitUrl = "wss://livekit.lorea.dev";

          inherit keyFile;

        };
        nginx = {
          enable = true;
          recommendedProxySettings = true;
          recommendedTlsSettings = true;
          # other Nginx options
          virtualHosts = {
            "lorea.dev" = {
              enableACME = true;
              forceSSL = true;
              locations."/.well-known/matrix" = {
                proxyPass = "http://127.0.0.1:6167$request_uri";
                proxyWebsockets = true; # needed if you need to use WebSocket
                extraConfig =
                  "proxy_headers_hash_max_size 2048;"
                  + "proxy_headers_hash_bucket_size 128;"
                  + "proxy_set_header Host $host;"
                  + "proxy_set_header X-Real-IP $remote_addr;"
                  + "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                  + "proxy_set_header X-Forwarded-Proto $scheme;";
              };
            };
            "matrix.lorea.dev" = {
              enableACME = true;
              forceSSL = true;
              locations."/" = {
                proxyPass = "http://127.0.0.1:6167$request_uri";
                proxyWebsockets = true; # needed if you need to use WebSocket
                extraConfig =
                  "proxy_headers_hash_max_size 2048;"
                  + "proxy_headers_hash_bucket_size 128;"
                  + "proxy_set_header Host $host;"
                  + "proxy_set_header X-Real-IP $remote_addr;"
                  + "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                  + "proxy_set_header X-Forwarded-Proto $scheme;";
              };
            };
            "livekit.lorea.dev" = {
              enableACME = true;
              forceSSL = true;
              locations = {
                "^~ /sfu/get" = {
                  priority = 400;
                  proxyPass = "http://127.0.0.1:8123$request_uri";
                };
                "^~ /healthz" = {
                  priority = 400;
                  proxyPass = "http://127.0.0.1:8123$request_uri";
                };
                "^~ /get_token" = {
                  priority = 400;
                  proxyPass = "http://127.0.0.1:8123$request_uri";
                };
                "^~ /" = {
                  extraConfig = ''
                    proxy_send_timeout 120;
                    proxy_read_timeout 120;
                    proxy_buffering off;

                    proxy_set_header Accept-Encoding gzip;
                    proxy_set_header Upgrade $http_upgrade;
                    proxy_set_header Connection "upgrade";
                  '';
                  priority = 400;
                  proxyPass = "http://127.0.0.1:7880$request_uri";
                  proxyWebsockets = true;
                };
              };
            };
          };
          commonHttpConfig =
            let
              realIpsFromList = lib.strings.concatMapStringsSep "\n" (x: "set_real_ip_from  ${x};");
              fileToList = x: lib.strings.splitString "\n" (builtins.readFile x);
              cfipv4 = fileToList (
                pkgs.fetchurl {
                  url = "https://www.cloudflare.com/ips-v4";
                  sha256 = "0ywy9sg7spafi3gm9q5wb59lbiq0swvf0q3iazl0maq1pj1nsb7h";
                }
              );
              cfipv6 = fileToList (
                pkgs.fetchurl {
                  url = "https://www.cloudflare.com/ips-v6";
                  sha256 = "1ad09hijignj6zlqvdjxv7rjj8567z357zfavv201b9vx3ikk7cy";
                }
              );
            in
            ''
              ${realIpsFromList cfipv4}
              ${realIpsFromList cfipv6}
              real_ip_header CF-Connecting-IP;
            '';
        };
      };
    systemd.services.lk-jwt-service.environment.LIVEKIT_FULL_ACCESS_HOMESERVERS = "lorea.dev";
    sops.secrets = {
      "hosts/myriorama/matrix/livekit" = { };
      "hosts/myriorama/matrix/client_id".owner = "authelia-wuffli";
      "hosts/myriorama/matrix/client_secret_digest".owner = "authelia-wuffli";
      "hosts/myriorama/matrix/client_secret".owner = "continuwuity";
    };
    security.acme = {
      acceptTerms = true;
      defaults.email = "admin@lunalorea.ch";
    };
    networking.firewall = {
      enable = true;
      allowedTCPPorts = [
        80
        443
        8448
        6167
        8123
      ];
    };
  };
}
