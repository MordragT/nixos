{
  config,
  ...
}:
{
  vaultix.secrets = {
    cloudflare = {
      file = ./secrets/cloudflare.age;
      owner = config.users.users.caddy.name;
      group = config.users.groups.caddy.name;
    };
    cachix.file = ./secrets/cachix.age;
  };

  mordrag = {
    containers = {
      # comfyui = {
      #   enable = true;
      #   port = 8188;
      # };
    };

    services = {
      caddy = {
        enable = true;
        secretFile = config.vaultix.secrets.cloudflare.path;
      };
      llama = {
        enable = true;
        port = 8080;
      };
      # lemonade = {
      #   enable = true;
      #   port = 8080;
      # };
      printing.enable = true;
      qpad = {
        enable = true;
        port = 3000;
        openFirewall = true;
      };
    };
  };

  services = {
    flatpak.enable = true;
    tailscale = {
      enable = true; # trayscale gui ?
      extraSetFlags = [ "--operator=tom" ];
      permitCertUid = config.services.caddy.user;
    };
    cachix-watch-store = {
      enable = true;
      cacheName = "mordrag";
      cachixTokenFile = config.vaultix.secrets.cachix.path;
      jobs = 2;
    };
    xserver.wacom.enable = true;
  };
}
