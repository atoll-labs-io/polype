---
adr: 0148
title: Le modèle de chaque étape se règle à part, la règle d'ADR-0032 restant la valeur par défaut
status: accepted
date: 2026-11-30
scope: story s230-model-follows-the-stage
supersedes: [ADR-0032]
superseded-by: []
---

# ADR-0148 — Le modèle de chaque étape se règle à part, la règle d'ADR-0032 restant la valeur par défaut

## Context and Problem Statement
ADR-0032 fait tourner planner, designer, QA et reviewer sur `Model strong` et l'implementer sur `Model light` ou `Model strong` selon la complexité ; il avait écarté « un modèle par rôle, réglé dans `AGENTS.local.md` ». La story s230 (#399) le demande maintenant, en plus de la règle par complexité, pour ne payer le modèle fort que là où les mesures de s227 le justifient. Il faut fixer la forme de ces réglages, ce que vaut une ligne absente, et laisser chaque projet qui ne règle rien sur le modèle d'avant.

## Considered Options
Classées par les critères du porteur (`## Ranking the options` du skill `capability-bricks`) : les trois premiers (libre ou auto-hébergeable, sobre en matériel, extensible) ne les départagent pas, toutes étant du texte dans `AGENTS.local.md` ; le quatrième, facile à manier pour une IA, les ordonne.
1. **Cinq réglages `Model plan`, `Model design`, `Model execute`, `Model qa`, `Model review`** — chacun vaut `auto` (la règle d'ADR-0032 : `Model strong`, et pour l'implementer la règle par complexité), un nom de modèle que l'outil Agent accepte (ce sous-agent le prend, quelle que soit la complexité), ou `—` (le modèle de la session) ; une ligne absente se lit `auto`. Une ligne par étape, lue comme `Model strong` aujourd'hui : un agent n'a rien à interpréter.
2. **Les mêmes cinq réglages, limités à `strong` · `light` · `auto`** — les noms de modèle restent dans `Model strong` et `Model light`, mais une étape ne peut pas prendre un troisième modèle (plus léger que `Model light`, par exemple), et chaque lecture passe par une indirection de plus.
3. **Un seul réglage `Stage models`, liste `étape=modèle` séparée par des virgules, `—` par défaut** — une seule ligne au gabarit, mais une valeur composée que chaque commande doit découper en prose, ce qu'un modèle lit moins sûrement qu'une ligne par réglage.
4. **Garder ADR-0032 tel quel** — rien à écrire, mais la story n'est pas faite.

## Decision Outcome
Chosen option: **option 1, cinq réglages `Model <étape>`**, décision du porteur du 2026-11-30 (d-0073) : la plus simple à manier pour un modèle et la seule qui laisse une étape prendre n'importe quel modèle.

Pour l'option 1 : la commande qui délègue lit le réglage de l'étape — `/po-drive` pour le planner et le designer, `/po-execute`, `/po-qa` et `/po-review` pour les leurs — et `/po-drive` reprend leur modèle mot pour mot, comme aujourd'hui. Le gabarit porte `auto` pour les cinq ; une ligne absente se lit `auto`, comme une ligne `Forge checks` absente se lit `—`, et ne fait pas s'arrêter la commande : un projet qui ne règle rien garde le modèle d'avant sans toucher son `AGENTS.local.md`. `/po-plan` et `/po-design` à la main restent sur le modèle de la session (ADR-0036). ADR-0032 reste `accepted` : sa règle devient la valeur `auto`.

### Consequences
- Good, because chaque étape peut quitter le modèle fort sur la foi des mesures de s227, sans toucher les autres.
- Good, because rien ne change pour un projet qui ne règle rien, même sans mettre à jour son `AGENTS.local.md`.
- Bad, because une ligne absente ne fait plus arrêter ces cinq lectures, à la différence des autres réglages lus par une commande : une faute de frappe dans le nom (`Model reveiw`) passe inaperçue et laisse `auto`, seul `polype check` nommant le réglage manquant.
- Neutral: les valeurs par défaut restent celles d'aujourd'hui ; le porteur les changera après les mesures de s227.
