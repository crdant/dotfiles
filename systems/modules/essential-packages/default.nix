{ pkgs, lib, options,... }:

let 
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;
  supportsHomebrew = builtins.hasAttr "homebrew" options;
  homebrewConfig = lib.optionalAttrs supportsHomebrew {
    homebrew = {
      enable = true;
      brews = [
        "osxutils"
        "tccutil"
        "watch"
      ];
      # the cask is signed by the developer, so macOS keeps its Accessibility
      # grant across updates; the ad-hoc-signed nixpkgs build loses it
      casks = [
        "espanso"
      ];
      masApps = {
        "Yubico Authenticator" = 1497506650;
      };
    };
  };
in (lib.mkMerge [
  {
    # Essential packages for system administration and daily use
    environment = {
      systemPackages = with pkgs; [
        glow
        gnumake
        gnupg
        home-manager
        jq
        neovim
        nh
        openssh
        ripgrep
        tailscale
        tmux
        tree
        wget
        yq-go
        yubico-pam
      ] ++ lib.optionals isDarwin [
        mas
        m-cli
        darwin.trash
        unstable.mole-cleaner
        uutils-coreutils
      ] ++ lib.optionals isLinux [
        pciutils
        psmisc
        unixtools.watch
        usbutils
        uutils-coreutils-noprefix
      ];
    };
    services = {
      tailscale.enable = isLinux;
    };
  }
  homebrewConfig
])
