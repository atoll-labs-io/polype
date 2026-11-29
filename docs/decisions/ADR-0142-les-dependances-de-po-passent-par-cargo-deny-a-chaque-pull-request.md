---
adr: 0142
title: Les dépendances de po passent par cargo-deny à chaque pull request
status: accepted
date: 2026-11-28
scope: story s220-po-dependencies-checked
supersedes: []
superseded-by: []
---

# ADR-0142 — Les dépendances de `po` passent par cargo-deny à chaque pull request

## Context and Problem Statement
`po` tire 43 crates de crates.io (`po/Cargo.lock`), dont plusieurs ont un build script qui tourne sur la machine de qui compile : `serde`, `serde_core`, `serde_json`, `proc-macro2`, `num-traits` par `autocfg` (#250, relevé par la revue de s164). Rien ne dit aujourd'hui qu'une crate du lockfile a reçu un avis RustSec, a été retirée de crates.io, vient d'une autre source ou change de licence. Les deux builds qui publient ou installent `po` lisent déjà le lockfile tel quel (`--locked`, `bin/po-release:121`, `bin/polype:877`), sans qu'aucun test ne le tienne pour `bin/polype`. Le dépôt est tenu par une seule personne.

## Considered Options
Classées par les critères du porteur : libre ou auto-hébergeable, sobre en matériel, capable de grandir, facile à manier pour une IA.

1. **cargo-deny en CI, builds de publication en `--locked`, cargo-vet en réserve** — cargo-deny est libre (MIT ou Apache-2.0), tourne en une minute sur le runner, sans service ni compte ; il lit la base RustSec, les sources, les licences et les doublons à chaque pull request. Un `deny.toml` versionné dit ce qui passe, un agent le lit et le modifie comme n'importe quel fichier.
2. **cargo-vet maintenant** — libre lui aussi, mais il demande un audit écrit pour chaque version de chaque crate, à refaire à chaque mise à jour : lourd pour un projet tenu seul, alors que `po` n'a que trois dépendances directes.
3. **Une relecture unique du lockfile** — on lit les build scripts une fois et on le note. Rien ne la refait à la mise à jour suivante, ni quand un avis paraît sur une version déjà relue.
4. **Ne rien faire** — aucun coût, et une version piégée d'une crate fait tourner son build script chez le porteur au prochain `cargo update` sans que personne le voie.

Pour l'endroit où tourne cargo-deny, deux formes :

- **A. Un workflow à part, `.github/workflows/deny.yml`**, qui appelle l'action officielle épinglée sur un commit ; `ci.yml` reste un simple appel de `bin/po-ci` (ADR-0105).
- **B. Une étape de plus dans le job `suite` de `ci.yml`** — un seul check à exiger, mais `ci.yml` cesse d'être un simple appel de `bin/po-ci` : il faudrait desserrer `tests/ci-on-every-pr.oracle.test.sh` et remplacer en partie l'ADR-0105.

## Decision Outcome
Chosen option: **l'option 1 sous la forme A**, tranchée par le porteur le 2026-11-26 (#250) pour l'option, et le 2026-11-28 (d-0065) pour la forme, parce que cargo-deny est libre, léger et automatique, et qu'un workflow à part laisse intacte la règle de l'ADR-0105. cargo-vet reste en réserve : il reviendra si les dépendances de `po` grossissent au point qu'une relecture par version vaille son coût.

### Consequences
- Good, because un avis RustSec, une crate retirée, une source autre que crates.io ou une licence hors de la liste rendent rouge le check `deny` d'une pull request, et `/po-ship` avec `Forge checks: required` ne fusionne pas tant qu'un check de la forge échoue.
- Good, because `ci.yml` et ses tests ne changent pas, et `bin/po-ci` reste la seule entrée de la suite.
- Bad, because un avis publié un matin rend rouge toutes les pull requests de ce jour-là, même celles qui ne touchent pas `po/` : il faut alors mettre la crate à jour (ce qui change `po/Cargo.lock`, donc monte la version de `po`, ADR-0122) ou ignorer l'avis dans `deny.toml` avec sa raison.
- Bad, because la personne doit ajouter le check `deny` aux checks exigés sur `main` (`docs/ci.md`) : tant qu'elle ne l'a pas fait, seule une fusion par `/po-ship` en attend le résultat.
- Neutral: l'action tourne dans un conteneur Docker sur un runner Linux x86_64 ; sur Forgejo Actions (#75), il faudra vérifier qu'elle tourne telle quelle, sinon installer le binaire de cargo-deny dans une étape. Un avis qui paraît entre deux pull requests n'est vu qu'à la suivante ou au prochain push sur `main` : aucun passage planifié n'est prévu.
