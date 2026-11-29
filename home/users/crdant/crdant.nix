{ inputs, config, pkgs, lib, ... }:

let
  isDarwin = pkgs.stdenv.isDarwin ;
  isLinux = pkgs.stdenv.isLinux ;

  # Forward-only key for the always-on gpg-agent side connection from the
  # Macs (see home.nix). `restrict` drops pty, agent/X11 forwarding and rc
  # files; `port-forwarding` re-allows -R so the sockets can be forwarded; the
  # forced command refuses anything that asks for a session.
  mashForwardKey = ''restrict,port-forwarding,command="${pkgs.coreutils}/bin/false" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJKKvErX/YWtyx/K7H/PoOE5A+4qW0DZvLXFmqY+HQtL mash agent forward'';

  authorizedKeys = import ./authorized-keys.nix
    ++ lib.optionals (config.networking.hostName == "mash") [ mashForwardKey ];
in
{
  # The user should already exist, but we need to set this up so Nix knows
  # what our home directory is (https://github.com/LnL7/nix-darwin/issues/423).
  users = {
    users.crdant = {
      home = if isDarwin then
        "/Users/crdant"
      else
        "/home/crdant";

      shell = pkgs.fish;
      description = "Chuck D'Antonio";

      openssh.authorizedKeys.keys = authorizedKeys;

    } // lib.optionalAttrs isDarwin {
      uid = 501;
    } // lib.optionalAttrs isLinux {
      isNormalUser = true;
      group = "crdant";
      extraGroups = [ "adm" "ssher" "sudo" "wheel" ];
    };
  } // lib.optionalAttrs isDarwin {
    knownUsers = [ "crdant" ];
  } // lib.optionalAttrs isLinux {
    groups.crdant = {
      gid = 1002;
    };
  };


  system = {
  } // lib.optionalAttrs isDarwin {
    primaryUser = "crdant";
    defaults = { 
      screencapture.location = "/Users/crdant/Documents/Outbox";
    };
  };
}
