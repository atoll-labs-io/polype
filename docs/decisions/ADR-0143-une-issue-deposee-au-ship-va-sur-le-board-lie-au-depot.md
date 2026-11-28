---
adr: 0143
title: Une issue déposée au ship va sur le board lié au dépôt
status: accepted
date: 2026-11-28
scope: story s223-ship-puts-issues-on-the-board
supersedes: []
superseded-by: []
---

# ADR-0143 — Une issue déposée au ship va sur le board lié au dépôt

## Context and Problem Statement
`po ship file <id> --file` dépose les constats ouverts par `gh api ... repos/<propriétaire>/<dépôt>/issues` (`po/src/ship/file.rs:431-440`) et ne touche jamais le board : il se recale à la main après chaque ship (#104). Le porteur a choisi le 2026-11-26 de traiter le board d'abord, l'agent de suivi complet de #92 étant écarté pour l'instant. Reste à dire comment `po` sait quel board viser : aucun réglage ne le nomme aujourd'hui (`method/templates/agents-local.md`), et GitHub rattache un board (Projects v2) à un dépôt par un lien que `gh repo view <dépôt> --json projectsV2` lit (essayé le 2026-11-28 sur gh 2.105.0 : la liste arrive sous la clé `Nodes`, chaque board avec `number`, `resourcePath`, `closed`, `url`).

## Considered Options
Classées par les critères du porteur : libre ou auto-hébergeable, sobre en matériel, capable de grandir, facile à manier pour une IA. Le board est une fonction de GitHub dans les trois premières : le premier critère ne les départage pas, et sous `Issue tracker: taskwarrior` ou `—` rien ne change.

1. **A. Détection du board lié au dépôt.** Après le dépôt, `gh repo view github.com/<propriétaire>/<dépôt> --json projectsV2` ; un seul board ouvert → chaque issue déposée y entre par `gh project item-add <numéro> --owner <login> --url <url>`, le login lu dans `resourcePath` (`/orgs/<login>/…` ou `/users/<login>/…`) ; aucun board ouvert, plusieurs, une lecture refusée (jeton sans `read:project`) ou un ajout refusé (sans droit d'écriture) laissent le dépôt réussi, et la réponse dit pourquoi l'issue n'est pas sur le board.
   - Pour : aucun réglage à connaître ni à tenir ; le board qu'une personne lie au dépôt suffit ; deux appels `gh` de plus, seulement quand une issue est déposée ; vérifiable par une doublure de `gh`.
   - Contre : un dépôt lié à plusieurs boards ouverts n'en reçoit aucun tant qu'un réglage (option B) n'existe pas ; le jeton de `gh` doit porter le scope `project`, faute de quoi la réponse le dit à chaque ship.
2. **B. Un réglage `Issue board` dans `AGENTS.local.md`** (`<propriétaire>/<numéro>` ou `—`), lu par `po ship file`.
   - Pour : explicite, tranche le cas de plusieurs boards ; aucun appel de lecture.
   - Contre : un réglage de plus à écrire à `/po-setup` et à tenir quand le board change ; il touche `method/templates/agents-local.md`, `/po-setup` et l'installateur, hors de l'`Owns` de s223 ; un réglage oublié laisse le board vide comme aujourd'hui.
3. **C. Le flux « Auto-add to project » du board GitHub**, que la personne configure sur le board ; la méthode dit que le board se remplit seul et `po` ne change pas.
   - Pour : aucun code, aucun appel.
   - Contre : un réglage côté forge qu'aucun script de Polype ne voit ni ne vérifie ; le nombre de ces flux par board est borné selon l'offre GitHub ; ne remplit pas le critère de la story (`po ship file` ajoute l'issue).
4. **D. Le board hors du périmètre de Polype**, dit par la méthode (l'autre issue que #104 laissait ouverte).
   - Contre : écartée par la décision du porteur du 2026-11-26.

Classement : **A**, puis B, puis C, D écartée. Sobriété : A coûte deux appels par ship qui dépose, B un réglage, C rien ; capacité à grandir : A suit le board que la personne lie sans rien réécrire, B se tient à la main ; maniement par une IA : A et B sont du code qu'une doublure vérifie, C un réglage de forge invisible. A passe devant B parce qu'il n'ajoute ni réglage ni prose, et qu'il reste compatible avec B : le cas de plusieurs boards se règle plus tard par un réglage qui prime sur la détection, sans défaire A.

## Decision Outcome
Chosen option: **A**, décision du porteur du 2026-11-28 (d-0066) : `po ship file` détecte le board lié au dépôt.

### Consequences
- Good, because une issue déposée au ship arrive sur le board sans geste à la main, et un board absent ou fermé ne fait jamais échouer le dépôt.
- Bad, because `po ship file` appelle `gh` deux fois de plus quand il dépose, et ces appels doivent être connus de chaque doublure de `gh` qui dépose une issue (`tests/journey/doubles/gh`).
- Neutral: plusieurs boards ouverts liés au dépôt donnent `several-boards` et aucun ajout ; un réglage (B) le trancherait dans une story à venir.
