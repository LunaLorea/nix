{ ... }: {
  imports = [
    ./arr
    ./attic
    ./auth
    ./cloudflared
    ./git
    ./immich
    ./koito
    ./mastodon
    ./matrix
    ./monitoring
    ./openssh
    ./searxng
    ./sftpgo
    ./thelounge
    ./vaultwarden
  ];

  security.acme = {
    acceptTerms = true;
    defaults.email = "admin@lunalorea.ch";
  };
}
