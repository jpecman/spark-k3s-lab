{
  description = "Spark on k3s practice lab: Python + PySpark";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        python = pkgs.python3.withPackages (ps: with ps; [
          pyarrow
          pyspark
        ]);
      in {
        devShells.default = pkgs.mkShell {
          packages = [ python pkgs.jdk17 ];
          JAVA_HOME = "${pkgs.jdk17}";
        };
      });
}
