# Intégration continue

## Ce qui tourne

Une seule entrée : `bin/po-ci`. Elle lit la commande `Test` de `AGENTS.local.md` (ici `bash tests/run.sh`, la suite complète) et la lance depuis la racine du dépôt, en transmettant sa sortie et son code de retour. Elle ne lit aucune variable de la forge et ne lance jamais `po-eval`, dont chaque run est payant (ADR-0105). Lancée à la main, elle fait exactement ce que fait la CI.

Tout changement de `po/` monte la version dans la même story, ensemble dans `po/Cargo.toml`, `po/Cargo.lock` et `POLYPE_VERSION` de `bin/polype`. `bin/po-version-check`, lancé par un test de la suite, compare le diff à sa base de fusion avec `origin/<Target branch>` et refuse sinon : une version qui ne monte pas, ou qui diffère entre ses trois endroits (ADR-0122, ADR-0125).

## Où

Sur les runners hébergés de GitHub, par `.github/workflows/ci.yml` : à chaque pull request et à chaque push sur `main`. Le job s'appelle `suite` ; il installe `jq` s'il manque, puis appelle `bin/po-ci`, sans autre étape. Le jeton du workflow n'a que le droit de lecture, et `actions/checkout` est épinglé sur un commit.

Sur une pull request, le checkout prend le commit de fusion que GitHub prépare avec le dépôt de base, avec tout l'historique (`fetch-depth: 0`) : `origin/main` y est la base, et le check juge la fusion de la pull request avec `main`, non plus sa tête. Le contournement par `head_ref` n'a plus lieu d'être depuis que s181 a corrigé #221 : la suite clone une source dont `main` pointe sur `HEAD`, et son `git pull` marche aussi depuis une HEAD détachée.

Les dépendances de `po/` ont leur propre workflow, `.github/workflows/deny.yml`, dans un job `deny` : il lance `cargo-deny check` sur `po/` à chaque pull request et à chaque push sur `main`, pour que `ci.yml` reste un simple appel de `bin/po-ci` (ADR-0105). Il passe au rouge sur une alerte RustSec, une crate retirée (yanked), une source autre que crates.io ou une licence hors de la liste de `deny.toml`. L'action et `actions/checkout` sont épinglés sur des commits. Une nouvelle alerte rend rouge toutes les pull requests jusqu'à la mise à jour de la crate (ce qui monte la version de `po`, ADR-0122), ou jusqu'à ce que `deny.toml` l'ignore avec sa raison. Voir [ADR-0142](decisions/ADR-0142-les-dependances-de-po-passent-par-cargo-deny-a-chaque-pull-request.md).

Passer à Forgejo Actions revient à déplacer ce fichier : Forgejo lit la même syntaxe (#75), et l'installation de `jq` se passe de `sudo` quand le runner tourne en root.

## Publier une version

1. Aucun passage réel ne précède une publication ([ADR-0140](decisions/ADR-0140-les-retours-d-usage-remplacent-le-passage-reel-avant-une-publication.md)) :
   les retours d'usage en tiennent lieu. `bin/po-eval real` reste utilisable à la main
   ([`docs/evals/real-run.md`](evals/real-run.md)).
2. La version a déjà été montée par la story qui a changé `po/`, ensemble dans `POLYPE_VERSION` de
   `bin/polype`, `version` de `po/Cargo.toml` et `po/Cargo.lock` : `bin/po-version-check` l'exige, et
   `bin/po-release` refuse de construire quand `bin/polype` et `po/Cargo.toml` diffèrent.
3. Poser le tag `v<version>` sur un commit de `main`, et sur aucun autre, puis le pousser.
4. Le `.github/workflows/release.yml` de `main` lance d'abord, dans chaque job,
   `bin/po-release --tag <tag> origin/main`, qui refuse un tag autre que `v<version>`, un commit
   tagué hors de `main`, et une version dont un commit de `main` a déjà porté une somme dans le
   `PO_SUMS` de `bin/polype`, même remplacée depuis par une version suivante. Il refuse aussi
   quand il ne peut pas lire ce qu'il compare : checkout superficiel, `origin/main` absent,
   historique illisible, ou `bin/polype` sans bloc `PO_SUMS`. Sur un refus, le job s'arrête avant
   de rien créer ni publier. Sinon il crée la release du tag, puis, sur un runner par plateforme
   (`linux-x86_64`, `linux-aarch64`, `macos-aarch64`), appelle `bin/po-release dist` et publie
   `po-<version>-<plateforme>` et son `.sha256`. Tant que les sommes n'ont pas atterri, relancer
   la release, tous ses jobs ou ceux en échec, garde la release existante et remplace les fichiers.
5. Depuis un clone de `main` à jour, tags compris (`git fetch --tags origin`) :
   `gh release download v<version> --pattern '*.sha256' --dir <dossier>`, puis
   `bin/po-release --sums <dossier> origin/main`, puis une pull request avec le `bin/polype`
   qu'il a écrit. `--sums` refuse quand le tag `v<version>` manque au clone ou n'est pas un commit
   de `origin/main`, et quand un `.sha256` n'est pas une ligne `<somme>  po-<version>-<plateforme>`
   d'une plateforme connue ; il n'écrit rien quand le bloc porte déjà ces sommes. Tant que la pull
   request n'a pas atterri, les installeurs compilent `po` depuis les sources.
   `--sums` ne prouve pas que les `.sha256` de la release sont ceux que le commit tagué a construits :
   prenez-les juste après la publication et faites atterrir les sommes seulement si personne d'autre
   que vous n'a pu écrire sur le dépôt ni sur ses releases entre-temps
   ([ADR-0129](decisions/ADR-0129-les-sommes-de-po-reposent-sur-l-ecriture-restreinte-au-porteur.md)).

Une fois les sommes atterries, la release de cette version refuse pour toujours de se relancer,
même après que les sommes d'une version suivante ont remplacé les siennes : une nouvelle
compilation changerait le binaire, et tous les installeurs le refuseraient. Publiez plutôt une
nouvelle version.

`bin/po-release` ne lit aucune variable de la forge, comme `bin/po-ci`. Sur Forgejo, seule change
l'étape qui publie (`gh release`) ; l'appel à `bin/po-release` reste le même (ADR-0105, ADR-0121).

## Ce que fait `Forge checks: required`

Avec `Forge checks: required` dans `AGENTS.local.md`, `/po-ship` en mode automatique attend que les checks de la forge passent sur le commit d'atterrissage avant de fusionner. Un check rouge, aucun check au bout de 30 minutes, ou une forge que `gh` ne sait pas lire : le ship s'arrête, la pull request reste ouverte, et la personne reçoit la liste des checks en échec avec leur lien. Avec `—`, ou sans la ligne, `/po-ship` fusionne comme avant.

## Le geste de la personne

Aucun agent ne règle la protection de `main`. Pour exiger le check sur GitHub :

1. Settings → Rules → Rulesets (ou Settings → Branches → règle de protection) pour `main`.
2. Cocher « Require status checks to pass ».
3. Ajouter les checks `suite` et `deny`.

Chacun de ces checks n'est proposé qu'après avoir tourné une première fois sur le dépôt.
