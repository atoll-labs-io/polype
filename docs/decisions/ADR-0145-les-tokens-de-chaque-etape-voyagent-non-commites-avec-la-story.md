---
adr: 0145
title: les tokens de chaque étape voyagent non commités avec la story
status: accepted
date: 2026-11-29
scope: story s227-tokens-are-measured
supersedes: []
superseded-by: []
---

# ADR-0145 — Les tokens de chaque étape voyagent non commités avec la story

## Context and Problem Statement
s227 veut que chaque étape d'une story (plan, design, exécution, QA, review) laisse le nombre de tokens de son subagent, et que `po state` l'additionne par story livrée (#399). Seul le chef de projet voit ce total, que le harnais lui rend à la fin de chaque appel ; `po state` lit ses signaux de confiance dans les fichiers de la story tels que le commit d'atterrissage les tient (`po/src/trust/mod.rs:51-94`). Aucun fichier existant ne vit du premier appel mesuré au dernier : le relevé `docs/verif/<id>.md` naît à l'exécution, le plan manque pendant la recherche et le design d'une story à écran (`method/agents/planner.md:32`), la voie courte n'a pas de recherche ; une section du plan ou du relevé est donc écartée d'emblée. Un fichier nouveau laissé non commité arrête le planner, le designer et l'implementer, dont la liste du travail non commité attendu est fermée (`method/agents/planner.md:22`, `method/agents/designer.md:20`, `method/agents/implementer.md:24`, `method/AGENTS.md:107`). Où vit la ligne et qui la commite change donc ce que porte une branche de story.

## Considered Options
Classées par les critères du porteur : libre ou auto-hébergeable, sobre en matériel, capable de grandir, facile à manier pour une IA. Les trois sont du code de `po` et des fichiers du dépôt, sans service.

- **A — `docs/tokens/<id>.md`, écrit et commité seul par `po record tokens`** — un commit `<id>: tokens (<étape>)` par étape mesurée sur `story/<id>` ; aucun contrat de subagent ni aucune Loi ne change, mais un verbe hors de `po/src/ship/` appelle le seul lanceur git qui écrit (ADR-0130), déjà ouvert une fois par l'ADR-0141.
- **B — le même fichier, laissé non commité** — `po record tokens` l'écrit sans commit, comme la recherche et le plan ; les listes du travail attendu (planner, designer, implementer, Loi 4) le nomment, le commit unique de l'implementer le prend avec le code, et `po ship land` commite le reste avec la revue.
- **C — hors de l'arbre, dans le dossier git du worktree, versé au relevé par `po ship land`** — invisible des agents, mais perdu si la lane est retirée avant le ship, rangé en deux endroits, et plus de code.

## Decision Outcome
Chosen option: **B**, tranchée par le porteur le 2026-11-29 (décision d-0070 de la boîte), contre A que le planner recommandait. Le fichier suit le chemin déjà tracé pour les documents d'une story : non commité tant qu'elle tourne, commité avec le code par l'implementer, puis avec la revue par `po ship land` (`po/src/ship/land.rs:432-452`). Le lanceur git qui écrit reste où l'ADR-0130 l'a mis : `po record tokens` ne fait aucun commit. A est écartée pour ce troisième appelant du lanceur et pour un commit de plus par étape sur la branche ; C parce qu'une lane retirée avant le ship perd ses mesures et que la donnée vivrait en deux endroits.

### Consequences
- Good, because `po record tokens` n'écrit qu'un fichier et ne lance aucun git qui écrit ; les portes ignorent `docs/` (`method/hooks/po-gate.sh:74-75`), et la ligne atterrit dans l'arbre de la story, où `po state` la lit comme les autres signaux.
- Bad, because quatre textes de la méthode (planner, designer, implementer, Loi 4) nomment un fichier de plus, à budget de mots constant, et chaque modèle qui les lit doit le connaître.
- Bad, because une mesure consignée après `po ship land` reste hors de l'atterrissage et salit le worktree, que `po ship clean` refuse alors de retirer (`dirty-worktree`) : celle de la review se consigne avant `/po-ship`.
- Neutral: `/po-plan` et `/po-design` lancés à la main tournent dans la session, sans total de subagent : leur étape reste sans ligne, et `po state` ne compte que ce qui a été relevé.
