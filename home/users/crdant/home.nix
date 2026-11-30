{ inputs, outputs, config, pkgs, lib, username, homeDirectory, gitEmail, profile, mashAgentForward ? false, ... }:

let
  isDarwin = pkgs.stdenv.isDarwin;

  # Always-on side connection to mash that carries nothing but the gpg-agent
  # forwards, so Rex sessions there (which can't forward unix sockets) can use
  # the YubiKey. It authenticates with a forward-only key held in 1Password
  # ("mash agent forward", Private vault) so reconnects don't need the YubiKey;
  # mash only accepts that key for port forwarding (see crdant.nix). Enabled
  # only by the host-qualified crdant@aguardiente and crdant@cachaca configs
  # in flake.nix.
  #
  # Uses its own ssh config (-F) so the interactive `Match host mash` stanzas
  # in config.d don't add their own forwards or swap the identity agent.
  mashForwardKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJKKvErX/YWtyx/K7H/PoOE5A+4qW0DZvLXFmqY+HQtL";
  gnupgDir = "${config.home.homeDirectory}/.gnupg";
  mashForwardConfig = pkgs.writeText "mash-agent-forward.ssh_config" ''
    Host mash-agent-forward
      HostName mash
      CanonicalizeHostName yes
      CanonicalDomains lab.shortrib.net shortrib.sh
      IdentityAgent "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
      IdentityFile ~/.ssh/id_mash_forward.pub
      IdentitiesOnly yes
      BatchMode yes
      StrictHostKeyChecking yes
      ExitOnForwardFailure yes
      ServerAliveInterval 30
      ServerAliveCountMax 3
      ForwardAgent no
      RemoteForward /run/user/1001/gnupg/S.gpg-agent ${gnupgDir}/S.gpg-agent.extra
      RemoteForward /run/user/1001/gnupg/S.gpg-agent.ssh ${gnupgDir}/S.gpg-agent.ssh
  '';

in
{
  # Import the full profile by default
  imports = [
    ../../profiles/${profile}.nix
  ];

  # Set user-specific secrets file for modules to use
  _module.args.secretsFile = ./secrets.yaml;

  programs.gpg.publicKeys = import ./gpg-keys.nix;

  home.file = lib.mkIf (isDarwin && mashAgentForward) {
    ".ssh/id_mash_forward.pub".text = mashForwardKey;
  };

  launchd.agents.mash-agent-forward = lib.mkIf (isDarwin && mashAgentForward) {
    enable = true;
    config = {
      Label = "io.shortrib.mash-agent-forward";
      ProgramArguments = [
        "/usr/bin/ssh" "-N" "-F" "${mashForwardConfig}" "mash-agent-forward"
      ];
      RunAtLoad = true;
      # Reconnect whenever ssh fails (sleep, network change, failed forward).
      KeepAlive = true;
      ThrottleInterval = 30;
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/mash-agent-forward.log";
    };
  };
}
