# T3 Code pour Linux, repackagé depuis le .deb officiel publié sur
# github.com/pingdotgg/t3code. Version, adresse et empreinte : sources.json,
# écrit par scripts/update.sh.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  xdg-utils,
  desktop-file-utils,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  gtk3,
  libayatana-appindicator,
  libdrm,
  libgbm,
  libglvnd,
  libnotify,
  libsecret,
  libuuid,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  libxscrnsaver,
  libxshmfence,
  libxtst,
  mesa,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
}:
let
  sources = lib.importJSON ./sources.json;
in
stdenv.mkDerivation {
  pname = "t3code";
  inherit (sources) version;

  src = fetchurl { inherit (sources) url hash; };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  # Bibliothèques chargées par Electron et les modules natifs (vérifiées par
  # autoPatchelfHook).
  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    libayatana-appindicator
    libdrm
    libgbm
    libglvnd
    libnotify
    libsecret
    libuuid
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    libxscrnsaver
    libxshmfence
    libxtst
    mesa
    nspr
    nss
    pango
    pipewire
    systemd
  ];

  unpackPhase = ''
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-permissions
  '';

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib $out/bin $out/share
    # Le .deb installe dans « /opt/T3 Code (Beta) » : chemin sans espaces ici.
    cp -r "opt/T3 Code (Beta)" $out/lib/t3code
    # Sans setuid dans le store : Electron passe par le sandbox des
    # namespaces utilisateur.
    chmod u-s $out/lib/t3code/chrome-sandbox

    # Modules natifs pour d'autres plateformes (musl, arm64), inutilisables
    # ici et que autoPatchelfHook ne saurait pas lier.
    find $out/lib/t3code -depth \( -name '*musl*' -o -name '*arm64*' \) -exec rm -rf {} +
    # Mise à jour intégrée : elle remplacerait le .deb avec dpkg, ce qui n'a
    # pas de sens dans le store ; les versions arrivent par ce flake.
    rm -f $out/lib/t3code/resources/app-update.yml

    cp -r usr/share/applications usr/share/icons usr/share/metainfo $out/share/
    substituteInPlace $out/share/applications/t3code.desktop \
      --replace-fail 'Exec="/opt/T3 Code (Beta)/t3code" %U' 'Exec=t3code %U' \
      --replace-fail 'Name=T3 Code (Beta)' 'Name=T3 Code'
    runHook postInstall
  '';

  postFixup = ''
    makeWrapper $out/lib/t3code/t3code $out/bin/t3code \
      --prefix PATH : ${lib.makeBinPath [ xdg-utils desktop-file-utils ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ libglvnd ]} \
      --add-flags "--ozone-platform-hint=auto"

    # Commande t3 (CLI du serveur, exécutée par l'Electron de l'app). L'app
    # écrit aussi ~/.t3/bin/t3 au lancement, mais avec un chemin du store
    # qui ne suit une mise à jour qu'au lancement suivant ; celle-ci est
    # toujours celle de la version installée.
    makeWrapper $out/lib/t3code/t3code $out/bin/t3 \
      --set ELECTRON_RUN_AS_NODE 1 \
      --add-flags $out/lib/t3code/resources/app.asar/apps/server/dist/bin.mjs
  '';

  meta = {
    description = "T3 Code, interface de bureau pour agents de code (.deb officiel repackagé)";
    homepage = "https://t3.codes";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "t3code";
  };
}
