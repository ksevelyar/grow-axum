{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
  };

  outputs = {
    nixpkgs,
    flake-utils,
    ...
  }:
    flake-utils.lib.eachDefaultSystem (
      system: let
        pkgs = import nixpkgs {inherit system;};
        cargoToml = pkgs.lib.importTOML ./Cargo.toml;
      in
        with pkgs; {
          packages.default = pkgs.rustPlatform.buildRustPackage {
            pname = cargoToml.package.name;
            version = cargoToml.package.version;
            src = ./.;
            cargoLock.lockFile = ./Cargo.lock;

            SQLX_OFFLINE = "true";
            RUSTFLAGS = "--cfg tokio_unstable";
            doCheck = false;
          };

          devShells.default = mkShell {
            buildInputs = [
              cargo-watch
              websocat
              sqlx-cli

              rust-analyzer
              postgres-language-server
              tokio-console

              cargo
              rustc
              rustfmt
              clippy

              (writeShellScriptBin "ci" ''
                set -euo pipefail
                cargo sqlx migrate run
                cargo sqlx prepare
                cargo fmt --all -- --check --color always
                cargo clippy --all-features --workspace -- -D warnings
                cargo test

                nix build
              '')
            ];
            DATABASE_URL = "postgres://postgres:postgres@localhost:5432/grow_axum";
            STORAGE_DIRECTORY = "storage";
            CORS_ORIGINS = "http://grow.localhost:3002";
            RUST_LOG = "info";
            JWT_SECRET = "very secret";
            RUSTFLAGS = "--cfg tokio_unstable";
          };
        }
    );
}
