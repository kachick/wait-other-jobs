{
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
    ghadiag = {
      url = "github:kachick/ghadiag";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      ghadiag,
    }:
    let
      forAllSystems = nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed;
    in
    {
      formatter = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgs.writeShellScriptBin "dprint-fmt" ''
          exec "${pkgs.lib.getExe pkgs.dprint}" fmt "$@"
        ''
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShellNoCC {
            env = {
              # Correct nixd inlay hints
              NIX_PATH = "nixpkgs=${nixpkgs.outPath}";
            };

            buildInputs =
              (with pkgs; [
                # For Nix environments
                # https://github.com/NixOS/nix/issues/730#issuecomment-162323824
                bashInteractive
                nixd

                nodejs_24
                (pnpm_10.override {
                  withNode = false;
                })
                typescript
                oxlint # Including tsgolint
                dprint
                typos

                # NOTE: Do NOT add actionlint as a dependency
                # - It does not target actions; it lints the user's side.
                # - It assumes major actions in a stable state, often causing problems between versions.
                # - Use https://github.com/github/vscode-github-actions and zizmor for a better solution to get hints.
                zizmor # TODO: Use latest if unstable nix channel is available
                gh-actions-lock

                # For fighting the GitHub API
                gh
                jq
                yq-go
                betterleaks
              ])
              ++ [
                ghadiag.packages.${system}.default
              ];
          };
        }
      );
    };
}
