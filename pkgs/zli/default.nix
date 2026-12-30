{ lib, stdenv, buildGo127Module, go_1_27, fetchFromGitHub, installShellFiles, nix-update-script }:

buildGo127Module rec {
  pname = "zli";
  version = "2.1.24";

  src = fetchFromGitHub {
    owner = "project-zot";
    repo = "zot";
    rev = "v${version}";
    hash = "sha256-ivl8E4Z4seoqoitvz1J2BIrH2blwfgnyQKxRxJPr+l4=";
  };

  vendorHash = "sha256-8Sk7DCsepmrNdgKfBGn+SArq+yLgAEWZzWALZZ5EnnQ=";

  subPackages = [ "cmd/zli" ];

  # Upstream injects ReleaseTag but `zli --version` never prints it
  postPatch = ''
    substituteInPlace pkg/cli/client/root.go \
      --replace-fail 'Str("commit", buildinfo.Commit)' \
                     'Str("release-tag", buildinfo.ReleaseTag).Str("commit", buildinfo.Commit)'
  '';

  # Mirrors upstream's `make cli`: the search tag enables the image and CVE
  # query commands, and the JSON v2 experiment is required to compile
  tags = [ "search" ];
  env = {
    CGO_ENABLED = 0;
    GOEXPERIMENT = "jsonv2";
  };

  ldflags = [
    "-s"
    "-w"
    "-X zotregistry.dev/zot/v2/pkg/buildinfo.ReleaseTag=v${version}"
    "-X zotregistry.dev/zot/v2/pkg/buildinfo.BinaryType=-search"
    "-X zotregistry.dev/zot/v2/pkg/buildinfo.GoVersion=go${go_1_27.version}"
  ];

  nativeBuildInputs = [ installShellFiles ];

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd zli \
      --bash <($out/bin/zli completion bash) \
      --fish <($out/bin/zli completion fish) \
      --zsh <($out/bin/zli completion zsh)
  '';

  # The test suite spins up registries and needs network access
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = with lib; {
    description = "CLI for the zot OCI registry";
    homepage = "https://zotregistry.dev";
    license = licenses.asl20;
    mainProgram = "zli";
  };
}
