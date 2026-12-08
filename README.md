# t3code

[T3 Code](https://t3.codes) (interface de bureau pour agents de code) pour
NixOS, repackagé depuis le `.deb` officiel publié sur
[pingdotgg/t3code](https://github.com/pingdotgg/t3code/releases). Suit les
versions stables ; les nightlies sont ignorées.

- `package.nix` : le paquet (dépaquetage du `.deb`, bibliothèques, lanceurs
  `t3code` pour l'app et `t3` pour la ligne de commande).
- `sources.json` : version, adresse et empreinte du `.deb`.
- `scripts/update.sh` : met `sources.json` à la dernière release stable, avec
  l'empreinte calculée par GitHub et recoupée avec `SHA256SUMS`.
- `.github/workflows/update.yml` : lance ce script toutes les heures et
  committe une nouvelle version après l'avoir construite.

La mise à jour intégrée de l'app est désactivée : les versions arrivent par
ce flake.

Utilisation :

```nix
inputs.t3code = {
  url = "github:Etienne-TR/t3code";
  inputs.nixpkgs.follows = "nixpkgs";
};
# Home Manager
home.packages = [ inputs.t3code.packages.x86_64-linux.default ];
```
