---
adr: 0146
title: Le reviewer consigne lui-même sa réponse par po record review
status: accepted
date: 2026-11-30
scope: story s228-review-reaches-the-record-unretyped
supersedes: []
superseded-by: []
---

# ADR-0146 — Le reviewer consigne lui-même sa réponse par `po record review`

## Context and Problem Statement
Aujourd'hui le reviewer rend sa réponse entière au chef de projet, qui la lit puis la retape dans un heredoc vers `po record review <id>` (`method/commands/po-review.md:33`, `method/commands/po-drive.md:92`) : une revue est payée trois fois, écrite, lue, réécrite (#399, s228). Pour que le texte ne passe plus par le chef de projet, il faut qu'il rejoigne `po record` par un autre chemin. Tout chemin touche une borne : soit le juge lance `po`, qui écrit pour lui la revue, la boîte de décisions et le `Private folder` (`po/src/record/security.rs:149-190`), hors de ses deux zones (ADR-0047) ; soit un fichier intermédiaire porte la réponse, constats de sécurité compris (ADR-0123). Le hook `po-bounds` ne lit aujourd'hui que les appels git du reviewer (`method/hooks/po-bounds.sh:762-777`), et laisse son Write et son Edit partout dans le worktree, `docs/reviews/` compris (`method/hooks/po-bounds.sh:291-299`).

## Considered Options
Classées par les critères du porteur : libre ou auto-hébergeable, sobre en matériel, capable de grandir, facile à manier pour une IA. Les trois sont du code de `po` et du hook, sans service ; elles se départagent sur la sobriété et la facilité.

- **A — le reviewer lance lui-même `po record review <id>`** depuis son worktree, sa réponse sur un heredoc quoté, et ne rend au chef de projet que la réponse JSON de `po`. Un refus de forme (`findings-shape`, `security-shape`, et le nouveau `status-lines`) se rattrape une fois dans son propre contexte, sans nouvel envoi. `po-bounds` en mode reviewer refuse son Write et son Edit sous `docs/` du worktree (la revue, le relevé, le plan) et sur chaque fichier d'oracle que nomme `## Acceptance tests` du plan validé, et tout `po record` autre que `review <son id>` sans `--composed`, lancé depuis le worktree de sa story. `po record review` refuse, sans rien écrire, tant qu'un fichier hors de `docs/` diffère du commit de la story (modifié ou non suivi) : une preuve de morsure non défaite ne laisse pas de verdict derrière elle. Le chef de projet compte les lignes `Recorded:` avant et après l'envoi (Grep), puis lance `po-gate findings-shape <id>` ; il ne lit jamais le texte. Coût : par `po`, le juge écrit la revue, la boîte et le `Private folder` ; le texte d'un constat de sécurité ne passe plus du tout par le chef de projet.
- **B — le reviewer écrit sa réponse dans un fichier du répertoire temporaire**, déjà permis par `po-bounds`, et le chef de projet lance `po record review <id> --answer <chemin>` sans l'ouvrir. Aucune borne ne bouge ; mais un refus de forme renvoie le reviewer en entier comme aujourd'hui, le texte des constats de sécurité reste en clair dans un fichier temporaire qu'il faut effacer, et l'outil Write des subagents refuse certains noms de fichiers (ADR-0102).
- **C — `po` lit la réponse dans la transcription du subagent** que Claude Code garde sur disque, le chef de projet ne passant que l'identifiant de l'appel. Aucune borne ne bouge, mais `po` dépend d'un format interne et non documenté du harnais, ce qui l'attache à une version de Claude Code.

## Decision Outcome
Chosen option: **A**, décision du porteur du 2026-11-30 (d-0071), parce qu'elle est la plus sobre (aucun nouvel envoi pour une réponse mal formée, aucun fichier intermédiaire) et la plus simple à manier pour un modèle (une commande dans le geste du reviewer). Elle étend ce que le juge écrit par `po` ; en contrepartie le porteur a demandé que `po-bounds` borne l'écriture du reviewer — rien à la main sous `docs/` ni dans un fichier d'oracle, aucun autre `po record` que `review` de sa propre story — et qu'une modification de code laissée après une preuve de morsure fasse refuser `po record review`. Le reviewer garde le droit de modifier le code le temps d'une preuve de morsure (ADR-0047). B reste le repli si cette borne se révèle insuffisante.

Contournements acceptés en plus de la liste d'ADR-0052 : une écriture par le shell hors git vers `docs/` ou un fichier d'oracle (`cat > …`, `sed -i`, `cp`), et `po` appelé sous un autre nom ou par une variable ; le hook arrête l'erreur, pas l'intention. Une telle écriture hors de `docs/` reste prise par le refus de `po record review`.

### Consequences
- Good, because le texte d'une revue n'est plus ni lu ni retapé par le chef de projet, et un refus de forme se corrige sans relancer la revue.
- Good, because le texte d'un constat `[security]` ne transite plus par le contexte du chef de projet.
- Bad, because le juge écrit, par `po`, la revue, une décision de la boîte et un fichier du `Private folder`, hors des deux zones d'ADR-0047.
- Good, because une preuve de morsure oubliée bloque la consignation au lieu de partir avec le verdict.
- Bad, because un fichier non ignoré que les tests laissent hors de `docs/` fait aussi refuser la consignation, jusqu'à ce que le reviewer l'enlève.
- Bad, because le chef de projet ne voit plus la réponse : une revue oubliée ou rejouée se détecte par le compte des lignes `Recorded:`, pas par lecture.
- Neutral: `po record review --composed` reste au seul chef de projet, pour le rapport bloqué qu'il compose ; l'effet se mesure par l'étape `review` des tokens de s227.
