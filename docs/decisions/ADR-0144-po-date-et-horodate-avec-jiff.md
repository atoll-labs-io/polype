---
adr: 0144
title: po date et horodate avec jiff
status: accepted
date: 2026-11-29
scope: story s226-po-leaves-chrono-for-jiff
supersedes: [ADR-0118]
superseded-by: []
---

# ADR-0144 — `po` date et horodate avec jiff

## Context and Problem Statement
L'ADR-0118 a donné à `po` la crate `chrono` pour dater ce qu'il écrit. Le premier vrai passage du check `deny` (ADR-0142) l'a trouvée sous l'avis RUSTSEC-2026-0543 : `chrono` n'est plus maintenue. Le porteur a fait ignorer l'avis dans `deny.toml` en attendant (d-0068), et `deny` ne reste strict sans exception que si `po` change de bibliothèque de dates (#576). Ce que `po` en demande est petit : l'heure locale à la seconde avec son décalage, l'heure UTC compacte, et la relecture d'une date RFC 3339 en secondes.

## Considered Options
Classées par les critères du porteur : libre ou auto-hébergeable, sobre en matériel, capable de grandir, facile à manier pour une IA. Les trois sont libres et ne demandent aucun service.

1. **jiff** (`Unlicense OR MIT`, crates.io), réduite à `std`, `tz-system` et `tzdb-zoneinfo` — API simple et proche de Temporal ; le fuseau local vient de la base tz du système (`TZ`, puis `/etc/localtime`). Mesures du planner, binaire de démonstration strippé : 0,72 Mo contre 0,44 Mo avec `chrono` ; `po/Cargo.lock` passe de 44 à 26 paquets, `iana-time-zone`, `wasm-bindgen` et `windows-core` sortent.
2. **time** — maintenue et libre, mais elle ne garantit pas le fuseau local dans un programme multithread sous Unix : `po` pourrait écrire `+00:00` là où la personne vit à `+01:00`.
3. **Garder chrono** — aucun travail, mais une crate qui ne reçoit plus de correctif, et une exception permanente dans `deny.toml`, contraire à ce que l'ADR-0142 veut du check.

## Decision Outcome
Chosen option: **jiff**, tranchée par le porteur le 2026-11-29 (#576), parce que son API est simple et proche de Temporal, et que son fuseau local est fiable par la base tz du système. Elle remplace `chrono` dans la liste des dépendances que l'ADR-0118 a fixée ; le reste de cette ADR tient.

### Consequences
- Good, because `deny.toml` n'ignore plus aucun avis, et le check `deny` redevient strict.
- Good, because les horodatages gardent leur forme (`2026-11-29T15:28:43+01:00`, `+00:00` en UTC, jamais `Z` ; `20261129T142843Z` en UTC compact), et jiff relit tout ce que `chrono` relisait.
- Bad, because le binaire grossit d'environ 0,3 Mo, que l'ADR-0118 avait déjà mesuré en écartant jiff.
- Neutral: une variable `TZ` illisible fait écrire `po` en UTC, comme `date(1)`, là où `chrono` se rabattait sur `/etc/localtime`. jiff est en 0.2 : une version 1.0 annoncée changera peut-être son API, et ce changement-là touchera `po/src/clock.rs` seul.
