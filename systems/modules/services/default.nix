{ pkgs, lib, options,... }:

let 
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;

  supportsOpenSshSettings = builtins.hasAttr "settings" options.services.openssh;
  openSshSettings = lib.optionalAttrs supportsOpenSshSettings {
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
    };
  };

  supportsOpenSshExtraConfig = builtins.hasAttr "extraConfig" options.services.openssh;
  openSshExtraConfig = lib.optionalAttrs supportsOpenSshExtraConfig {
    extraConfig = ''
      StreamLocalBindUnlink yes 
    ''; 
  };

  # Rex login server. One root process identifies callers through tailscaled,
  # maps them to an OS account, and runs a Rex server as that account. The
  # options exist only where flake.nix imports inputs.rex.nixosModules.default
  # (the NixOS hosts); nix-darwin has no services.rex, so this is skipped there
  # and the macOS Rex app runs the server instead.
  supportsRex = builtins.hasAttr "rex" options.services;
  rexConfig = lib.optionalAttrs supportsRex {
    services.rex.loginServer = {
      enable = true;

      # systemd holds /run/rex/login-server.sock (and the Serve socket) and
      # starts the login server on the first connection instead of at boot.
      socketActivation = true;

      # The module writes these to /etc/rex/accounts.jsonc. It does not create
      # the account; user-management/crdant.nix does.
      accounts.crdant.principals = [ "tailscale:crdant@shortrib.io" ];
      defaults."tailscale:crdant@shortrib.io" = "crdant";

      # Reachable from the tailnet as https://<host>.<tailnet>.ts.net. Serve
      # runs inside tailscaled, so no firewall port is opened. Port 7297 (the
      # module default) leaves 443 free; the Rex CLI tries both.
      tailscaleServe.enable = true;
    };
  };
in lib.mkMerge [
  # System services configuration
  { 
    services = {
      openssh = lib.mkMerge [
        {
          enable = true;
        }
        openSshSettings
        openSshExtraConfig
      ];
    };

  }
  rexConfig
]
