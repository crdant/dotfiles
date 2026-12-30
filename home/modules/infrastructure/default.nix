{ inputs, outputs, options, config, pkgs, lib, ... }:

let
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;
in {
  # Infrastructure and cloud-agnostic tools
  home = {
    packages = with pkgs; [
      cloudflared
      doggo
      leftovers
      oidc-agent
      # unstable.packer
      restic
      talosctl
      opentofu
      terraform-lsp
      openbao
    ];

    sessionVariables = { 
      OIDC_SOCK = "$XDG_RUNTIME_DIR/oidc-agent.sock";
    };
  };
  
  programs = {
    # Terraform-specific Neovim configuration
    neovim = {
      initLua = lib.mkAfter ''
        -- Terraform language server
        require('terraform_lsp')
      '';
    };
    
    zsh = {
      oh-my-zsh = {
        plugins = [
          "vault"
          "terraform"
        ];
      };
    };
  };
  
  systemd = lib.mkIf isLinux {
    user.services.oidc-agent = {
      Unit.Description = "OIDC agent";
      Service.ExecStart = "${pkgs.oidc-agent}/bin/oidc-agent --console --bind_address=%t/oidc-agent.sock";
      Install.WantedBy = [ "default.target" ];
    };
  };
  
  xdg = {
    configFile = {
      "nvim/lua/terraform_lsp.lua" = {
        source = ./config/nvim/lua/terraform_lsp.lua;
      };
    };
  };
}
