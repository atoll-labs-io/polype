---
adr: 0149
title: Le modèle de la session s'écrit dans le fichier local du projet, depuis un réglage à part
status: accepted
date: 2026-11-30
scope: story s231-setup-writes-the-session-model
supersedes: []
superseded-by: []
---

# ADR-0149 — Le modèle de la session s'écrit dans le fichier local du projet, depuis un réglage à part

## Context and Problem Statement
ADR-0036 laisse le modèle de la session hors de portée des commandes : `/po-research`, `/po-plan` et `/po-design` à la main conseillent de lancer la session sur `Model strong`, et la personne le règle à la main, projet par projet. Claude Code lit une clé `"model"` dans les réglages d'un projet, empilés ainsi : global < `.claude/settings.json` < `.claude/settings.local.json`. Le porteur veut que l'installation de Polype pose cette clé (#398). Il faut fixer d'où vient la valeur, quel fichier la reçoit, et ce qui se passe quand ce fichier porte déjà une valeur.

## Considered Options
D'où vient la valeur :
- **Un réglage à part, `Session model`** — un nom de modèle que Claude Code accepte, ou `—` pour ne rien écrire.
- **La valeur de `Model strong`** — aucun réglage de plus, mais le modèle de la session suivrait celui des subagents, alors que le porteur veut les choisir séparément (Fable pour la session, `opus` pour les subagents), et `Model strong: —` voudrait dire « le modèle de la session », une boucle.

Quel fichier la reçoit :
- **`.claude/settings.local.json`, jamais commité** — réglage d'une machine ; l'installeur l'ajoute au `.gitignore` du projet.
- **`.claude/settings.json`, commité** — partagé par tous les clones, donc imposé à des contributeurs qui n'ont peut-être pas accès à ce modèle.

## Decision Outcome
Chosen option: **un réglage `Session model`, écrit dans `.claude/settings.local.json`**, décision du porteur du 2026-11-29 (#398) : le modèle de la session est un choix de la personne sur sa machine, pas une règle du dépôt, et il se règle indépendamment des subagents. Avec `Session model: —`, rien n'est écrit.

Ce que le plan de s231 a fixé dans ce cadre, sans le porteur :
- L'installeur (`install`, `init`, `update` d'un projet) fusionne `"model"` dans le fichier avec `jq`, comme le hook `SessionStart` dans `.claude/settings.json` : les autres clés restent, un fichier qui n'est pas un objet JSON n'est pas touché, et il dit sur `stderr` ce qu'il a écrit et où. `/po-setup` l'obtient en relançant l'installeur.
- Une valeur déjà présente et différente est remplacée, et la ligne nomme l'ancienne et la nouvelle : `AGENTS.local.md` est la seule source, et qui veut garder une valeur posée à la main met `Session model: —`.
- Une ligne absente se lit comme `—` (rien n'est écrit) ; l'installeur et `check` la nomment comme tout réglage manquant (ADR-0043).
- Le gabarit porte `Session model: —` : un projet qui ne choisit rien ne change pas, et le modèle du porteur reste la valeur de ses projets, pas celle de la méthode.
- `remove` ne touche ni au fichier ni à sa ligne de `.gitignore`.

Ce que cet ADR ajoute à ADR-0036, qui reste `accepted` : aucune commande ne choisit toujours le modèle du contexte qui l'exécute, mais un projet peut désormais fixer celui sur lequel ses sessions démarrent. Le conseil « lancer la session sur `Model strong` » vaut pour un projet à `Session model: —`.

### Consequences
- Good, because chaque projet démarre sur le modèle choisi sans réglage à la main, et aucun clone n'hérite du choix d'une autre machine.
- Bad, because la valeur ne voyage pas : chaque machine, et chaque worktree de story où l'on ouvrirait une session, ne l'a qu'après une installation lancée à cet endroit.
- Bad, because une valeur posée à la main dans `settings.local.json` est remplacée à la prochaine installation tant que `Session model` porte un autre nom ; seule la ligne sur `stderr` le signale.
- Neutral: la valeur par défaut `—` est un choix du plan ; le porteur peut en mettre une autre dans le gabarit.
