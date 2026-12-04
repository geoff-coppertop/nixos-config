# Support Fins: a static, client-side web app (nothing uploads), so hosting it
# is nginx serving the package's files behind Traefik, same shape as the
# skyaware UI in modules/adsb.nix.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) literalExpression mkEnableOption mkIf mkMerge mkOption types;
  mkTraefikRoute = import ../lib/traefik-route.nix;
  cfg = config.custom.supportFins;
in {
  options.custom.supportFins = {
    enable = mkEnableOption "Support Fins, the browser-based breakaway support-fin generator";

    package = mkOption {
      type = types.package;
      default = pkgs.callPackage ../pkgs/support-fins.nix {};
      defaultText = literalExpression "pkgs.callPackage ../pkgs/support-fins.nix {}";
      description = "The Support Fins package; its output is the static site root.";
    };

    port = mkOption {
      type = types.port;
      default = 8731;
      description = "Loopback port nginx serves the site on; the only port routed through Traefik.";
    };

    subdomain = mkOption {
      type = types.str;
      default = "support-fins";
      description = "Traefik subdomain. Also add it to custom.dns.subdomains so it resolves on the LAN.";
    };
  };

  config = mkIf cfg.enable (mkMerge [
    {
      services.nginx = {
        enable = true;
        virtualHosts.support-fins = {
          listen = [
            {
              addr = "127.0.0.1";
              inherit (cfg) port;
            }
          ];
          root = "${cfg.package}";
          # Mirrors upstream's nginx.conf: no build step or content hashes, so
          # the app's own modules are never cached; only the vendored three.js
          # tree is immutable per package revision.
          extraConfig = ''
            absolute_redirect off;
            add_header Cache-Control "no-store, must-revalidate";
            if ($request_uri ~ ^/index(\.html)?(\?|$)) { return 301 /; }
          '';
          locations."^~ /vendor/".extraConfig = ''
            add_header Cache-Control "public, max-age=31536000, immutable";
          '';
        };
      };
    }

    # Self-register Traefik route
    (mkIf config.custom.traefik.enable {
      services.traefik.dynamicConfigOptions.http = mkTraefikRoute {
        name = "support-fins";
        inherit (cfg) port subdomain;
        inherit (config.custom.traefik.acme) domain;
      };
    })
  ]);
}
