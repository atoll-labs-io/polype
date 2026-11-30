---
adr: 0147
title: Le ship se lance en une commande qui enchaîne ses sous-étapes
status: accepted
date: 2026-11-30
scope: story s229-ship-runs-as-one-command
supersedes: []
superseded-by: []
---

# ADR-0147 — Le ship se lance en une commande qui enchaîne ses sous-étapes

## Context and Problem Statement
L'ADR-0130 a fait entrer le ship dans `po` par un verbe à sous-étapes (`forge`, `land`, `push`, `file`, `clean`) et a classé dernière l'option C, « une seule commande `po ship <id>` qui enchaîne tout ». `/po-ship` enchaîne donc ces sous-étapes en prose (`method/commands/po-ship.md:18-56`), et le chef de projet les a lancées une à une de s216 à s226 : autant de tours et de tokens pour une suite mécanique (#399). s229 demande qu'une commande de `po` mène tout le ship, le modèle n'écrivant plus que la description de la pull request et gardant le tri des constats de sécurité (`--hold`). Il reste à choisir comment cette commande est bâtie, et quand le modèle donne son jugement, ce qui revient en partie sur le classement de l'ADR-0130.

## Considered Options
Classées par les critères du porteur : libre ou auto-hébergeable, sobre en matériel, capable de grandir, facile à manier pour une IA. Les quatre sont du code de `po` ou de la prose, sans service : le premier critère ne les départage pas.

1. **A — `po ship <id>` lance ses propres sous-étapes comme des processus enfants** du même binaire (`std::env::current_exe()`), lit l'objet JSON de chacune et s'arrête là où une sous-étape s'arrête, en reprenant sa réponse telle quelle. Le jugement est donné à l'appel : `--body-file` (la description), `--hold` et `--fixed` (des numéros de ligne de la revue), `--routes`. Avant tout envoi, `po ship file <id>` sans `--file` sert de preuve d'atterrissage ; une lane déjà atterrie passe directement au dépôt des constats et au nettoyage, sans porte ni contrôle, comme l'étape 0 de `/po-ship`. Les lignes de `--hold` et `--fixed` sont vérifiées par le lecteur de revue de `po ship file` (`po/src/ship/file.rs:213`) sur la revue du worktree, celle que `ship land` commite telle quelle (`po/src/ship/land.rs:433-453`), avant toute écriture.
   - Pour : les cinq sous-étapes, leurs réponses et leurs tests restent tels quels ; un arrêt est par construction celui de la sous-étape, avec son `error` et son code de sortie ; chaque sous-étape reste essayable seule (ce qui faisait préférer A dans l'ADR-0130). Un appel pour le modèle, relancé jusqu'au bout.
   - Contre : un processus par sous-étape (quelques millisecondes contre une attente des checks qui peut durer trente minutes) ; la commande relit par leurs noms des champs que le compilateur ne relie pas aux sous-étapes : seuls les tests tiennent ce lien.
2. **B — la même commande, en un seul processus** : chaque sous-étape rend une valeur typée et seul le sommet imprime.
   - Pour : le compilateur tient le lien entre les étapes ; aucun processus de plus.
   - Contre : il faut réécrire les cinq modules (`po/src/ship/`, environ 2 900 lignes), dont les chemins d'erreur impriment là où ils échouent (`land.rs:198`, `:210`, `:300`, `push.rs:96-102`) ; un diff bien plus large sur du code déjà relu, pour la même réponse au modèle.
3. **C — une commande en deux temps**, qui s'arrête avant la pull request pour demander la description et après l'atterrissage pour demander les constats retenus, comme l'option C de l'ADR-0130.
   - Pour : le tri des constats se fait sur la liste que rend `po ship file` après l'atterrissage, comme aujourd'hui.
   - Contre : trois appels et deux reprises du modèle au lieu d'un, soit l'essentiel du coût que #399 veut retirer.
4. **D — rien ne change** : `/po-ship` enchaîne les sous-étapes en prose (ADR-0130).
   - Contre : ne répond pas à la story.

Classement : **A**, puis B, C et D. Sur la sobriété, A et B se valent (un processus de plus ne compte pas devant l'attente des checks), C coûte des tours de modèle ; sur la capacité à grandir, B est un peu mieux armé que A, mais une étape ajoutée est un appel de plus dans l'un comme dans l'autre ; sur la facilité pour une IA, A et B donnent le même appel unique, C trois. A passe devant B sur le risque : il laisse intact du code relu et testé.

## Decision Outcome
Chosen option: **A**, décision du porteur du 2026-11-30 (d-0072) : `po ship <id>` lance ses sous-étapes comme des processus enfants du même binaire.

### Consequences
- Good, because le ship d'une story tient en un appel, que `/po-ship` lance en arrière-plan et relance tel quel après une coupure ou une fusion humaine.
- Good, because chaque arrêt d'aujourd'hui reste celui de la sous-étape qui le porte, au même endroit et avec la même raison.
- Bad, because le tri des constats de sécurité se fait avant l'atterrissage, sur la revue du worktree, et non plus sur la liste rendue après : le texte est le même, mais une ligne mal choisie n'est plus vue qu'à la relecture de la revue.
- Neutral: l'ADR-0130 reste acceptée : les sous-étapes demeurent, et `/po-setup` lit toujours `po ship forge` seul.
