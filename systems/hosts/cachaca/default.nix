{ inputs, outputs, pkgs, ... }:
{
  imports = [
    ../../roles/workstation.nix 
  ];

  nix.enable = false;

   homebrew = {
     taps = [
       { name = "keycardai/tap"; trusted = true; }
     ];
     casks = [
      "granola"
      "hyperframes"
      "keycard"
      "teamwork-graph-cli"
      "webex"
    ];
  };

} 
