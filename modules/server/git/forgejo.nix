{
  config,
  lib,
  ...
}:
let
  cfg = config.modules.server.git.forgejo;
in
{
  options.modules.server.git.forgejo = {
    enable = lib.mkEnableOption "forgejo";
  };
  config = lib.mkIf cfg.enable {
    services = {
      forgejo = {
        enable = true;
        useWizard = false;
        user = "git";

        database = {
          type = "postgres";
          user = "git";
          name = "git";
          createDatabase = true;
        };

        lfs = {
          enable = true;
          contentDir = "/mnt/pool/forgejo/lfs";
        };

        settings = {

          oauth2_client = {
            USERNAME = "nickname";
            ENABLE_AUTO_REGISTRATION = true;
            REGISTER_EMAIL_CONFIRM = false;
            OPENID_CONNECT_SCOPES = "email profile groups";
            ACCOUNT_LINKING = "login";
          };

          server = {
            LANDING_PAGE = "explore";
            DOMAIN = "git.lorea.dev";
            ROOT_URL = "https://git.lorea.dev/";
            HTTP_ADDR = "127.0.0.1";
            HTTP_PORT = 8300;

            # SSH support
            DISABLE_SSH = false;
            START_SSH_SERVER = false; # deactivate internal ssh server
            SSH_DOMAIN = "git.lorea.dev";
            BUILTIN_SSH_SERVER_USER = "git";
            SSH_PORT = 22;
            SSH_EXPOSE_ANONYMOUS = false;
          };

          repository = {
            MAX_CREATION_LIMIT = 0;
          };

          admin = {
            DISABLE_REGULAR_ORG_CREATION = true;
          };

          ui = {
            SHOW_USER_EMAIL = false;
            DEFAULT_SHOW_FULL_NAME = false;
          };

          session = {
            COOKIE_SECURE = true;
            PROVIDER = "db";
            PROVIDER_CONFIG = "";
            SESSION_LIFE_TIME = 86400 * 5;
          };

          service = {
            DISABLE_REGISTRATION = false;
            ALLOW_ONLY_EXTERNAL_REGISTRATION = true;
            SHOW_REGISTRATION_BUTTON = false;
            ENABLE_INTERNAL_SIGNIN = false;
            ENABLE_NOTIFY_EMAIL = false;
            DEFAULT_KEEP_EMAIL_PRIVATE = true;
            WHITELISTED_URIS = "";
          };

          cache = {
            ADAPTER = "redis";
            HOST = "network=unix,addr=${config.services.redis.servers.forgejo.unixSocket},db=1";
            ITEM_TTL = "72h";
          };

          "service.explore" = {
            DISABLE_USERS_PAGE = true;
          };

          actions = {
            ENABLED = true;
            DEFAULT_ACTIONS_URL = "https://git.lorea.dev";
          };
          # Sending emails is completely optional
          # You can send a test email from the web UI at:
          # Profile Picture > Site Administration > Configuration >  Mailer Configuration
          mailer = {
            ENABLED = true;
            SMTP_ADDR = "";
            SMTP_PORT = 465;
            FROM = "forgejo@lorea.dev";
            USER = "luna.zehnder@kolabnow.ch";
            PASSWD_URI = "file:/run/secrets/hosts/myriorama/git/forgejo/smtp_pw";

          };

          federation = {
            ENABLED = false;
          };

          # NOT actually oidc
          openid = {
            ENABLE_OPENID_SIGNIN = false;
            ENABLE_OPENID_SIGNUP = true;
            WHITELISTED_URIS = "auth.wuffli.art";
          };
        };
      };

      nginx = {
        enable = true;
        recommendedProxySettings = true;
        recommendedTlsSettings = true;
        virtualHosts."git.lorea.dev" = {
          forceSSL = true;
          enableACME = true;
          extraConfig = ''
            access_log syslog:server=unix:/dev/log;
            error_log stderr;
            error_log /var/log/nginx/error.log debug;
          '';
          locations."/" = {
            proxyPass = "http://127.0.0.1:8300";
          };
        };
      };

      redis.servers.forgejo = {
        enable = true;
        user = config.services.forgejo.user;
        save = [ ];
        openFirewall = true;
      };
    };

    users.users = {
      git = {
        home = config.services.forgejo.stateDir;
        useDefaultShell = true;
        group = "git";
        isSystemUser = true;
      };
    };

    users.groups.git = { };

    networking.firewall.allowedTCPPorts = [
      8300
    ];

    environment.systemPackages = [
      # For CLI management
      config.services.forgejo.package
    ];

    sops.secrets = {
      "hosts/myriorama/git/forgejo/smtp_pw".owner = "git";
      "hosts/myriorama/git/forgejo/admin_pw".owner = "git";
      "hosts/myriorama/git/forgejo/oidc_client_secret/authelia".owner = "authelia-wuffli";
      "hosts/myriorama/git/forgejo/oidc_client_id".owner = "authelia-wuffli";
    };
  };
}
