{ rustPlatform, fetchFromGitHub, pkg-config, openssl, fontconfig, libgit2 }:

rustPlatform.buildRustPackage rec {
  pname = "herdr-nvim";
  version = "1.4.0";

  src = fetchFromGitHub {
    owner = "ChmaraX";
    repo = "herdr-nvim";
    rev = "3c0fe1281c4983d29c92aa6f0973f765da0cc13a";
    hash = "sha256-4eRxcgtLqN2F6e0E0USrKikc8wE2BjLNJl2hK/t8wUU=";
  };
  cargoHash = "sha256-1j8rQdubUs6Jnd2xKNM1KaaNBCE++q3jDT3na/l+QrM=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ openssl fontconfig libgit2 ];

  # The upstream desktop integration tests require a running Herdr app.
  doCheck = false;

  postInstall = ''
    cp -R lua plugin "$out/"
    printf '%s\n' '${version}' > "$out/runtime-stamp"
    mkdir -p "$out/share/herdr-app"
    cp -R herdr-app/mods "$out/share/herdr-app/"
  '';
}
