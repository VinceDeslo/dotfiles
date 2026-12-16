{pkgs, ...}: {
  home.packages = with pkgs; [
    auth0-cli
    buf
    (callPackage ./duckdb-cli.nix {})
    grpcurl
    nats-server
    natscli
    pgformatter
    postgresql
    protobuf
    protoc-gen-es
    protoc-gen-go
    sqlite
  ];
}
