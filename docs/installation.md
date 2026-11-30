# Installer Polype

`bin/polype` pose la méthode, la rafraîchit, l'ausculte et la retire. Il ne réécrit jamais les
réglages d'un projet (`AGENTS.local.md`), sauf pour y ajouter des notes déplacées, ni ses documents.
Un fichier à soi qui porte le nom d'un des siens l'arrête avant toute écriture : il ne le déplace
qu'avec `--set-aside` (voir « Les collisions »). Sous `~/.claude/polype/`, la charge utile, qui se
signe dans `payload.sums`, un fichier qu'il n'a pas posé l'arrête toujours (ADR-0095).

Deux poses, deux rôles. La pose **globale** met les commandes, les subagents et les skills dans
`~/.claude/`, donc dans tous les projets à la fois. La pose **projet** met dans le dépôt ce qui lui
appartient : les templates, le gate, `AGENTS.md`, `.gitignore`. Avec
`Project CLAUDE file: absorbed`, le projet ne garde ni `CLAUDE.md`
ni `CLAUDE.local.md` : Claude Code ne lit `AGENTS.md` que tant qu'aucun de ces deux fichiers
n'existe, et l'installeur absorbe ceux qu'il trouve (ADR-0086). Avec `kept`, il les garde et met
`@AGENTS.md` en tête du `CLAUDE.md` pour que les règles soient lues aussi (ADR-0089).

Polype vise tout agent ou harness ; pris en charge aujourd'hui : Claude Code ; prévu ensuite :
Codex (ADR-0005), sans date. Pour un autre outil, il faut ouvrir une issue sur
`atoll-labs-io/polype`, avec le modèle `.github/ISSUE_TEMPLATE/harness-support.md`. Les poses
ci-dessous sont celles de Claude Code.

```
polype install --global                pose commandes, subagents, skills et charge utile dans ~/.claude
polype update  --global                rafraîchit la pose globale
polype check   --global                version posée et fichiers qui ont dérivé
polype remove  --global                reprend la pose globale
polype init    <projet> [--hooks]      active un projet servi par la pose globale
polype install <projet> [--hooks]      pose tout dans un seul projet, sans rien de global
polype update  <projet> [--hooks]      rafraîchit ce qui n'a pas bougé, signale ce qui a été modifié
polype check   <projet>                version, fichiers qui ont dérivé, réglages manquants
polype remove  <projet>                reprend ce qui a été posé
polype help                            l'aide ci-dessus
```

Une sous-commande inconnue, une option inconnue, un projet manquant, `--global` et un projet donnés
ensemble, ou aucune cible du tout : sortie 2 avec l'usage sur `stderr`. Une copie de Polype
incomplète — un répertoire source manquant — arrête `install`, `update` et `init` en **1** avant
d'écrire quoi que ce soit, plutôt que de poser zéro fichier en annonçant une réussite.
`bin/polype-dev-install <projet>` reste un alias de `polype install <projet>` pour les scripts
existants.

## Installation globale

`polype install --global` écrit dans `~/.claude`, ou dans `$CLAUDE_CONFIG_DIR` si cette variable est
définie — la convention de Claude Code, donc une configuration déplacée est suivie sans réglage
supplémentaire.

| Source | Destination |
| --- | --- |
| `method/commands/` | `~/.claude/commands/` |
| `method/agents/` | `~/.claude/agents/` |
| `method/skills/` | `~/.claude/skills/` |
| `bin/` | `~/.claude/polype/bin/` |
| `method/` | `~/.claude/polype/method/` |

`method/word-budget`, le budget de mots que lit `po-lint`, voyage dans la charge utile avec `method/` ; aucune pose dans un projet ne le dépose.

`~/.claude/polype/` est la **charge utile** : le script et la méthode qu'il livre, côte à côte, si
bien que `~/.claude/polype/bin/polype` retrouve sa méthode par `../method` sans chemin en dur. C'est
cette copie-là qu'on lance au quotidien, indépendamment du dépôt cloné — elle n'est pas sur le
`PATH`, à quoi un lien symbolique répond :

```
ln -sf "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/bin/polype" ~/.local/bin/polype
```

L'installeur suit les liens symboliques pour retrouver sa méthode : lancé par `~/.local/bin/polype`,
il travaille avec la charge utile qui se trouve à côté du script pointé, jamais à côté du lien.

La pose globale n'écrit ni `AGENTS.md`, ni `.gitignore`, et ne touche pas à `core.hooksPath` : ces
trois-là appartiennent à un projet. Elle ne retire jamais un fichier qu'elle
n'a pas posé — une commande personnelle dans `~/.claude/commands/` survit à `remove --global` — et
elle ne supprime pas `~/.claude` lui-même. Un agent, une commande ou une skill à soi qui porte le
nom d'un des siens l'arrête avant toute écriture, comme dans un projet (voir « Les collisions »).

## Le binaire `po`

`po` est la commande qu'un agent extérieur interroge ([`interface-agent.md`](interface-agent.md)).
Il y en a un par machine (ADR-0117), à la racine de la charge utile :
`${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po`, à côté de `version`, comme un fichier d'état que la
règle des fichiers étrangers d'ADR-0095 laisse en place.

`install` et `update`, en `--global` comme sur un projet, le posent à la fin de la pose. La pose
d'un projet crée donc `~/.claude/polype/` s'il n'existe pas, pour y mettre le seul `po`.

**D'où il vient.** De préférence, le binaire précompilé que publie la release du tag
`v<version>` :
`https://github.com/atoll-labs-io/polype/releases/download/v<version>/po-<version>-<plateforme>`,
où la plateforme est `linux-x86_64`, `linux-aarch64` ou `macos-aarch64` (ADR-0121). L'installeur
ne le prend que si `bin/polype` porte, dans son bloc `PO_SUMS`, la somme SHA-256 attendue pour ce
nom ; il le télécharge (`curl`, sinon `wget`, en HTTPS seulement) à côté de `po`, calcule sa somme
(`sha256sum`, sinon `shasum -a 256`), et ne le renomme sur `polype/po` que si elle est la bonne.
Un `po` déjà en place avec la somme attendue est gardé sans rien télécharger.

**Ce que la somme prouve.** Que le binaire posé est exactement celui dont la somme est écrite dans
le `bin/polype` relu et versionné : la somme ne voyage pas à côté du téléchargement, un fichier
remplacé sur la release ou en chemin est donc refusé. Elle ne prouve **pas** que ce binaire a été
compilé depuis ces sources : le runner hébergé qui l'a construit reste de confiance. Elle ne dit
pas non plus qu'il tournera : un binaire Linux construit sur un runner récent demande une glibc
récente ; sur une machine plus ancienne, force la compilation (plus bas).

**Le repli sur les sources.** Dans ces cas, et dans cet ordre, l'installeur le dit sur `stderr` puis
compile `po` comme avant (`cargo build --release --locked` sur les sources `po/` du clone, puis une
copie à côté renommée sur `polype/po`) :

```
polype: POLYPE_PO_FROM_SOURCES is set; building po from sources
polype: neither sha256sum nor shasum found; building po from sources
polype: no prebuilt po <version> for <plateforme>; building po from sources
polype: could not download <url>; building po from sources
```

La troisième vient aussi tant que `PO_SUMS` ne porte aucune somme pour cette version. Pour forcer la
compilation, lance la commande avec `POLYPE_PO_FROM_SOURCES=1`. La variable `POLYPE_PO_FETCH`
nomme une commande appelée à la place du téléchargement, avec l'URL et le fichier à écrire : la
suite de tests la met à `false`, si bien qu'elle ne télécharge jamais rien.

**Le refus.** Une somme différente ne pose rien, garde le `po` en place et fait sortir la commande
en **1**, une fois la méthode posée :

```
polype: po refused: <url> has sha256 <trouvée>, bin/polype expects <attendue>; <chemin> kept as it was
```

Il n'y a pas de repli dans ce cas : un téléchargement altéré se signale, il ne se contourne pas.

Hors de ce refus, rien de cette étape n'arrête la pose ni ne change son code de sortie ; chaque cas
où `po` n'est pas compilé est dit sur `stderr` :

```
polype: cargo not found; po was not built, <chemin> is missing (install Rust, then rerun)
polype: cargo could not build po, <chemin> is missing:
polype: no po sources in <charge utile>; po was not built, <chemin> kept as it was
```

La première vient sans `cargo` sur le `PATH` : installe Rust, puis relance la même commande. La
deuxième est suivie de la sortie de `cargo`. La troisième vient d'un run depuis la charge utile, qui
ne porte pas les sources : il garde le `po` qu'il trouve, ou le laisse manquant.

Chaque `po` posé, précompilé ou compilé, laisse à côté de lui `polype/po.sum`, une ligne
`<sha256> <version> <prebuilt|sources>` que lit `check` (`-` à la place de la somme sans outil
SHA-256). Un run qui ne pose pas `po` laisse ce fichier tel quel.

Le binaire porte la version de l'installeur. Quand le `.polype/version` d'un projet en dit une
autre, `po state` répond quand même et ajoute l'avertissement `method-version-mismatch`.

## Activer un projet

Une fois le global posé, `polype init <projet>` dépose dans le dépôt ce qui doit y vivre, et rien de
plus :

| Source | Destination |
| --- | --- |
| `method/templates/` | `.polype/templates/` |
| `method/hooks/` | `.polype/hooks/` (rendus exécutables) |

plus `AGENTS.md`, les trois lignes de `.gitignore` décrites plus bas (quatre avec un `Session model`),
le hook `SessionStart` fusionné dans `.claude/settings.json` : fusionné, jamais posé, ce fichier
reste hors du manifeste ; et le modèle de `Session model` dans `.claude/settings.local.json`.
Aucune copie des commandes, des subagents ni des skills : ils sont déjà globaux. Si
`~/.claude/polype/version` manque, `init` le dit sur `stderr` et pose quand même le volet projet.

`polype install <projet>` reste la pose complète dans un seul dépôt, sans rien de global : elle
ajoute au tableau ci-dessus `.claude/commands/`, `.claude/agents/` et `.claude/skills/`. C'est la
bonne forme pour un dépôt partagé dont on ne contrôle pas le `~/.claude` des autres.

Ouvrir une session suffit : le chef de projet reprend le projet. Le hook `SessionStart` que la pose
ajoute à `.claude/settings.json` lui donne l'état lu sur le disque et dans git — étape du cadrage,
stories prêtes, voies en vol, ce qui attend un humain — sans commande à taper.

### Le hook des bornes de l'implementer

Le frontmatter du subagent `implementer` déclare un hook PreToolUse sur `Edit`, `Write` et `Bash`
qui appelle `.polype/hooks/po-bounds.sh implementer`. Le script refuse une écriture hors de
`docs/` et hors de l'`Owns` committé de la story dont le worktree `story/<id>` contient le chemin.
Côté git, il refuse :
- partout : `git switch`, `stash`, `push` et `worktree add` ;
- hors d'un dépôt jetable sous `${TMPDIR:-/tmp}` (même définition que pour le reviewer) :
  `git checkout`. Dans ce dépôt jetable, chaque chemin nommé et chaque cible de redirection d'un
  appel git doivent rester sous le répertoire temporaire, et un clone local lancé de là passe par
  `file://` (ADR-0072) ;
- partout aussi, depuis s62 : `git update-ref`, et `git branch` avec `-f`, `--force`, `-D`, `-M` ou
  `-C`, seuls ou groupés (`-fD`) ;
- hors d'un worktree sur une branche `story/*` : `commit`, `reset`, `merge`, `rebase`,
  `cherry-pick`, `revert`, `am` et `pull`.

Ce qu'il ne voit pas (ADR-0050) : un texte entre guillemets, ou le corps d'un heredoc à délimiteur
cité, n'est pas lu comme une commande — c'est voulu, une citation n'est pas un ordre, sauf si un
shell lit ce corps. Il ne lit pas non plus une variable `$VAR` qui contient `git`, ni un alias git.
Pour `implementer` et `qa`, il ne refuse pas `GIT_DIR=… git reset`, `git --git-dir=… reset` ou
`git fetch . HEAD:main`. Il ne voit pas davantage les redirections du shell hors du dépôt jetable,
ni un `cp`. Pour tout cela, la revue garde son propre contrôle d'ownership.

Le script a besoin de `jq` ; sans lui, il refuse tout.

Après une mise à jour par `polype install --global`, relance `polype init <projet>` dans chaque
projet et committe le nouveau `.polype/hooks/po-bounds.sh` sur la branche cible : le subagent global
appelle déjà le script, et tant qu'il manque au projet,
le hook fermé refuse toute écriture de l'implementer.

Limite de confiance : avec `polype install <projet>`, les subagents vivent dans `.claude/agents/`,
et Claude Code n'exécute les hooks de leur frontmatter qu'une fois accepté le dialogue de confiance
du dossier — jamais dans une session `claude -p`, où les bornes ne sont **pas** tenues. Avec
l'installation globale, les subagents de `~/.claude/agents/` exécutent leurs hooks sans cette
condition.

`po state` le rend dans `bounds`, et `po run` refuse de lancer le chef de projet (`bounds-unproven`)
tant que ce n'est pas `held`. `held` exige `implementer.md`, `qa.md` et `reviewer.md` dans
`${CLAUDE_CONFIG_DIR:-$HOME/.claude}/agents/`, chacun étant le subagent de Polype dont le
frontmatter porte son nom et appelle `.polype/hooks/po-bounds.sh <nom>` comme la pose globale
l'écrit (un `reviewer.md` à soi, du même nom, ne compte pas) ; aucun des trois dans
`.claude/agents/` du dépôt, car Claude Code préfère la copie du projet, dont les hooks attendent le
dialogue de confiance ; et un `.polype/hooks/po-bounds.sh` exécutable dans le projet. Un
projet posé par `polype install <projet>` est donc `unproven`, même quand la pose globale existe
aussi ; voir [`interface-agent.md`](interface-agent.md), « `run` et `continue` ».

### Le mode reviewer

Le frontmatter du subagent `reviewer` appelle `.polype/hooks/po-bounds.sh reviewer` sur `Edit`,
`Write` et `Bash` (ADR-0047, précisée par ADR-0051 et ADR-0052).
Le hook est un garde-fou contre les erreurs d'un agent de bonne foi, pas une barrière contre un
contournement délibéré : ADR-0052 liste les contournements connus, acceptés tels quels, et un
nouveau s'y ajoute par une ADR.

Le reviewer travaille dans deux zones. Dans le worktree de la story, il écrit hors de `.git` et n'a
de git que les verbes de lecture, plus `git checkout -- <chemin>` et `git restore`. Dans un dépôt
jetable sous `${TMPDIR:-/tmp}`, il écrit librement et lance tout verbe sauf `push` et `send-pack`, à
condition que chaque chemin nommé après le verbe (un mot, `--opt=valeur`, `-o<valeur>`)
se résolve sous le répertoire temporaire. Pour lire un dépôt hors de cette zone, il passe par une
URL `file://<chemin>`.

Une redirection n'est pas un chemin de git : `2>/dev/null` et `2>&1` passent. Dans le dépôt jetable,
la cible d'une redirection vers un fichier, lue depuis le dossier du shell, doit elle aussi rester
sous le répertoire temporaire.

Partout, le hook refuse `push`, `send-pack`, `--git-dir`, `--work-tree`, `GIT_DIR=`,
`GIT_WORK_TREE=`, `GIT_CONFIG_PARAMETERS=` et `GIT_CONFIG_COUNT=`, ainsi qu'un `core.worktree`
posé par `-c` ou `--config-env`, quelle que soit sa casse. Il refuse aussi une commande git hors des
deux zones, le checkout principal compris, ou lancée dans un dossier qu'il ne sait pas lire.

Un projet dont le `.polype/hooks/po-bounds.sh` date d'avant s70 refuse chaque appel du reviewer
(« mode inconnu ») et bloque donc toute revue : relance `polype init <projet>`, puis committe le
script sur la branche cible.

## Suivre `~/.claude/polype/` avec chezmoi

La pose globale est faite pour être synchronisée entre machines (ADR-0004).

**Ce qui se suit** : `~/.claude/polype/bin/`, `~/.claude/polype/method/` et
`~/.claude/polype/payload.sums`, la signature de la charge utile, versionnés avec la méthode, plus
les commandes, subagents et skills posés dans `~/.claude/`. C'est exactement ce qui doit être
identique partout. Sans `payload.sums`, la charge utile lancée depuis elle-même ne livre rien
(ADR-0095).

**Ce qui ne se suit pas** :
- `~/.claude/polype/manifest`, `~/.claude/polype/checksums`, `~/.claude/polype/version`, le
  binaire `~/.claude/polype/po` et son relevé `~/.claude/polype/po.sum` : ces cinq fichiers
  décrivent l'état d'**une** machine, et `po` est posé pour sa plateforme. Synchronisés, une
  machine hériterait du manifeste d'une autre et `remove` y supprimerait des chemins qu'elle n'a
  jamais posés. À exclure explicitement des dotfiles.
- l'`AGENTS.local.md` d'un projet et l'état de ce projet (`.polype/`, `AGENTS.md`, `docs/`) : ils
  vivent dans le dépôt du projet, en git, pas dans les dotfiles.
- tout secret : jeton, `.env`, clé. Les dotfiles partent sur un remote.

**Mettre à jour une autre machine** : synchroniser les dotfiles, puis lancer la charge utile fraîche
sur elle-même — `~/.claude/polype/bin/polype install --global` — pour réécrire le manifeste et les
empreintes locales ; la charge utile se repose sur elle-même sans se détruire. `polype check
--global` dit ensuite ce qui a dérivé, charge utile comprise. Chaque projet suit avec `polype init
<projet>`.

Une charge utile non signée, posée avant ADR-0095, s'arrête là : `install`, `update` et `init`
lancés depuis elle demandent de relancer une fois la pose depuis un dépôt Polype,
`<clone>/bin/polype install --global`, qui écrit `payload.sums`. Un run depuis la charge utile ne
livre que ce que `payload.sums` signe : un fichier qu'une version plus récente ne signe plus n'est
pas reposé, et sort comme tout fichier que Polype ne livre plus.

Un fichier de la charge utile dont le contenu diffère de ce que `payload.sums` signe est une
retouche. Un run depuis la charge utile le laisse tel quel et ne le pose nulle part, ni sur la
copie active ni dans le `.polype/` d'un projet : il dit `polype: modified, left as it is:
polype/<chemin>`, le compte dans « left modified », message final d'`install --global` compris, et
garde l'empreinte signée, si bien que `polype check --global` continue de le lister (ADR-0095).

## Ce qui est posé dans un projet

| Source | Destination | `init` | `install <projet>` |
| --- | --- | --- | --- |
| `method/commands/` | `.claude/commands/` | non | oui |
| `method/agents/` | `.claude/agents/` | non | oui |
| `method/skills/` | `.claude/skills/` | non | oui |
| `method/templates/` | `.polype/templates/` | oui | oui |
| `method/hooks/` | `.polype/hooks/` (rendus exécutables) | oui | oui |

En plus des copies, `init` comme `install <projet>` :
- réécrit `AGENTS.md` = les règles de la méthode, puis `---`, puis l'`AGENTS.local.md` du projet ;
  un `AGENTS.md` écrit à la main va d'abord à la fin d'`AGENTS.local.md`, sous
  `## Notes moved from AGENTS.md`, quel que soit `Project CLAUDE file` (ADR-0088). Sans
  `AGENTS.local.md`, il attend en `AGENTS.md.before-polype` et Polype note sa somme dans
  `.polype/agents-md-aside` ; la première pose qui trouve un `AGENTS.local.md` l'y absorbe, tant
  que la copie n'a pas changé depuis, et le dit. Tout autre `AGENTS.md.before-polype`, y compris
  une copie retouchée ou laissée par un installeur plus ancien, n'est ni absorbé ni supprimé, et
  chaque pose le nomme sur `stderr` ; à la personne d'en reporter les notes dans `AGENTS.local.md`
  ou de le supprimer (ADR-0112, ADR-0128) ;
- traite le `CLAUDE.md` et le `CLAUDE.local.md` de la racine selon `Project CLAUDE file` (ADR-0089).
  Avec `absorbed`, la valeur du template, il les absorbe avant d'assembler `AGENTS.md` (ADR-0086) :
  leur contenu, sans la ligne `@AGENTS.md`, va à la fin d'`AGENTS.local.md` sous
  le titre `## Notes moved from CLAUDE.md`, puis le fichier est supprimé et l'installeur le dit sur
  `stderr`. Un `CLAUDE.local.md`, même privé et ignoré par git, est déplacé lui aussi dans
  `AGENTS.local.md`, qui est commité, puis dans `AGENTS.md` : c'est la décision du propriétaire
  consignée dans `docs/decisions-log.md`. Un fichier qui ne contenait que l'import est supprimé sans
  rien ajouter. Avec `kept`, les deux fichiers restent : `@AGENTS.md` est mis en tête du
  `CLAUDE.md`, créé s'il n'existe qu'un `CLAUDE.local.md`, et un `CLAUDE.md` lien symbolique est
  laissé tel quel, signalé sur `stderr`. Sans la ligne, sans `AGENTS.local.md` ou avec une autre
  valeur, l'installeur ne touche à aucun des deux, le dit sur `stderr` et la pose continue : lancer
  `/po-setup`, puis reposer de la même façon, `polype init .` pour un projet activé par `init`
  (la commande conseillée, même si `update` garde désormais ce mode), `polype update .` après un
  `install <projet>`. Le `CLAUDE.md` global de l'utilisateur (`~/.claude/CLAUDE.md`) n'est jamais
  touché ; tant qu'un `CLAUDE.md` sans `@AGENTS.md` existe dans le projet, Claude Code le lit
  **à la place** d'`AGENTS.md` ;
- ajoute au `.gitignore` la racine des worktrees (`Worktree root` lu dans `AGENTS.local.md`,
  `.worktrees/` par défaut) et `.env*`, une seule fois chacun, puis l'emplacement `Decision inbox`
  du gabarit (`.polype/inbox/`), où `po` écrit les décisions qui attendent le porteur, jamais dans
  git (ADR-0107) ; il le dit sur `stderr` quand il ajoute cette ligne ;
- avec `--hooks`, pointe `core.hooksPath` sur `.polype/hooks` — et seulement si ce réglage est vide
  ou déjà le nôtre : un `core.hooksPath` existant est laissé tel quel, à charger de chaîner
  `.polype/hooks/pre-commit` depuis là ; ce pre-commit refuse aussi, sur toute branche, un
  `CLAUDE.md` ou un `CLAUDE.local.md` ajouté ou modifié à n'importe quelle profondeur (sa
  suppression passe) ;
- fusionne avec `jq` le hook `SessionStart` (`.polype/hooks/po-session.sh`) dans le
  `.claude/settings.json` du projet, créé s'il manque : les autres clés et les autres hooks restent
  tels quels, et une pose répétée ne le duplique pas. Le fichier n'entre pas dans le manifeste. Sans
  `jq`, la pose continue, saute ce seul hook et le dit sur `stderr` ; un `settings.json` qui n'est
  pas un objet JSON valide n'est pas touché ;
- écrit le réglage `Session model` d'`AGENTS.local.md` comme clé `"model"` du
  `.claude/settings.local.json` du projet, créé s'il manque, fusionné avec `jq` comme le hook :
  les autres clés restent. `Session model: —`, ou une ligne absente (que l'installeur nomme comme
  tout réglage manquant), n'écrit rien. Il ajoute d'abord `.claude/settings.local.json` au
  `.gitignore`, une seule fois, et le dit sur `stderr` : le modèle reste propre à la machine, et
  une ligne du projet ne dépend pas des exclusions globales de chacun. Il dit aussi sur `stderr` le
  modèle écrit et le fichier ; une valeur différente déjà présente est remplacée, et les deux valeurs
  sont nommées — `Session model: —` garde un modèle choisi à la main. Une pose qui retrouve la même
  valeur ne dit rien (ADR-0149).

Ces fichiers, `.claude/settings.json` compris, se commitent sur la branche cible pour que les
worktrees de story en héritent ; `.claude/settings.local.json`, jamais.

### Les collisions

Une collision est un fichier que Polype s'apprête à poser, que son manifeste ne connaît pas et dont
le contenu diffère du sien : le fichier de quelqu'un, par exemple un agent `reviewer.md` ou une
skill écrits à la main. Un lien symbolique à cet endroit en est toujours une, où qu'il pointe.
Toutes sont cherchées avant la première écriture : la pose s'arrête en **1**, nomme chacune sur
`stderr` et ne change rien (ADR-0088).

Relancée avec `--set-aside`, la pose déplace chaque collision en `<chemin>.before-polype`, puis pose
les siens. Si un `<chemin>.before-polype` existe déjà, rien n'est déplacé et rien n'est écrit. La
règle vaut à l'identique dans `~/.claude/` pour la pose globale et dans `.claude/` ou `.polype/`
pour un projet. `remove` remet chaque fichier mis de côté à sa place, sauf quand la copie qui le
couvrait a été modifiée à la main : les deux restent alors en place (ADR-0092). Un `AGENTS.md` écrit
à la main n'est pas une collision : il est absorbé, comme le dit la liste ci-dessus.

Une pose `--set-aside` qui échoue après ses déplacements (un `.polype` qui est un fichier, par
exemple) ne les défait pas : elle finit sur une ligne par fichier déplacé,
`polype: set aside before this stop: <ancien> -> <nouveau>`. Une fois la cause réglée, relancer
la même commande pose les fichiers de Polype aux chemins libérés, et `remove` remettra les
fichiers mis de côté (ADR-0112).

Sous `~/.claude/polype/`, `--set-aside` ne s'applique plus (ADR-0095, qui remplace ADR-0088 sur ce
seul point). Une collision y arrête la pose comme sans l'option. Il en va de même d'un fichier
**étranger** : ni fichier d'état, ni listé au manifeste, ni livré par la source (run depuis un
dépôt) ou signé par `payload.sums` (run depuis la charge utile), lien compris. Un
`<chemin>.before-polype` laissé là par une pose plus ancienne est étranger, quoi que dise le
manifeste. `*.next` et `*.polype-next` ne sont des fichiers d'état qu'à la racine de la charge
utile : plus bas, ils sont étrangers comme les autres (ADR-0112, qui remplace ADR-0095 sur ce seul
point). `install`, `update` et `init` sortent en **1** sans rien écrire, avec une ligne par
fichier, à déplacer hors de la charge utile :

```
polype: not laid down by Polype, inside the payload: <chemin>
```

## Les fichiers d'état

Trois fichiers d'état vivent dans `.polype/` pour un projet, dans `~/.claude/polype/` pour la pose
globale ; un projet en a deux de plus, `.polype/mode` et `.claude/.polype-checksums`, et la pose
globale un, `payload.sums`, décrits plus bas.

| Fichier | Contenu |
| --- | --- |
| `manifest` | un chemin par ligne : tout ce que la dernière pose a écrit |
| `checksums` | le `cksum` de chaque fichier au moment où il a été posé |
| `version` | la version installée |
| `payload.sums` | global seulement : la signature de la charge utile, `cksum` et chemin, ADR-0095 |
| `mode` | projet seulement : `init` ou `project`, le mode que garde `update` (ADR-0091) |
| `po` | global seulement, un par machine : le binaire `po`, voir « Le binaire `po` » |
| `po.sum` | global seulement, à côté de `po` : sa somme SHA-256, sa version, son origine |

Une pose ou une mise à jour globale lancée depuis un dépôt écrit `payload.sums` avec une ligne par
fichier de `bin/` et `method/` ; un run depuis la charge utile garde celui qu'elle a apporté.

Aucun de ces fichiers n'est listé dans le manifeste : ils ne s'effacent donc jamais eux-mêmes au
passage suivant. Le manifeste est ce qui permet de supprimer les fichiers d'une version précédente
sans toucher à ceux du projet ; les empreintes sont ce qui permet de distinguer un fichier intact
d'un fichier modifié à la main.

`po run` et `po continue` laissent deux fichiers de plus, propres à la machine, sous le dossier
commun de git du projet (`.git/` du checkout principal, partagé par ses worktrees), donc hors de
l'arbre de travail et jamais dans git :

| Fichier, sous `<dossier commun de git>/polype/` | Contenu |
| --- | --- |
| `lead-session.json` | la session lancée par `po run` : `session` (UUID), `started`, `command` |
| `run.lock` | le verrou d'un lancement en cours, qui porte le pid de son `po` |

Le verrou est retiré à la fin du lancement. Celui qu'un `po` mort laisse, ou qui a plus de dix
minutes, est repris par le lancement suivant.

Une pose ou une mise à jour de projet qui vient de poser le `po` de sa version retire de
`<dossier commun de git>/polype/` chaque fichier ordinaire qu'un `po` plus ancien y a laissé et que
celui-ci ne lit plus, en le nommant
(`polype: removed <chemin>: left by an older po, not read by po <version>`). Elle garde les fichiers
du tableau et leurs fichiers transitoires (`.lead-session.json.<pid>.tmp`, `run.lock.<pid>.stale`),
n'entre dans aucun dossier — la boîte de décisions est gardée —, ne suit aucun lien et ne touche
jamais un fichier suivi par git. Un projet hors de git n'a rien à nettoyer ; une pose `--global`
non plus.

Le programme que `po` lance est `claude`, ou celui que nomme la variable `PO_CLAUDE` quand elle est
posée, comme le font les tests avec un remplaçant.

`.polype/mode` est commité avec le reste de `.polype/`. `update` le lit avant de choisir quoi
poser ; quand il manque, il déduit le mode du manifeste : sans ligne sous `.claude/commands/`, c'est
`init`. `install <projet>` ne le lit pas : il reste le moyen de passer un projet en pose complète.

`.claude/.polype-checksums` existe parce que, dans un projet, les empreintes des copies de
`.claude/` ne sont pas dans `.polype/checksums` mais à côté d'elles (ADR-0087) : le `cksum` de
chaque copie de `.claude/` au moment où ce checkout l'a posée. Ce fichier appartient à un seul
checkout et reste ignoré par git : quand git ne l'ignore pas déjà, l'installeur ajoute la
ligne `.claude/.polype-checksums` au `.gitignore`. Il n'entre jamais dans le manifeste, et `check`
lit les deux fichiers d'empreintes. `.polype/checksums` ne garde que les fichiers de `.polype/`.
`init` ne pose aucune copie sous `.claude/`, donc n'écrit pas ce fichier. Une actualisation de
`.polype/` arrivée par une pull request ne fait donc plus passer les copies d'un autre checkout pour
modifiées à la main.

## `install` ou `update`

`install` écrase : il repose la totalité de la méthode par-dessus ce qui est là, supprime les
fichiers que le manifeste listait et que cette version ne livre plus, et réécrit les fichiers
d'état. C'est la première pose, et le moyen de revenir à une méthode propre. Rien n'est supprimé
avant que la liste des fichiers à poser n'ait été lue, et chaque fichier est écrit à côté puis
renommé sur sa destination : en `--global`, la charge utile que l'installeur lit vit sous
`~/.claude/polype/`, donc à l'intérieur même de ce qu'il repose.

`update` ménage le travail local : il supprime les fichiers d'une version précédente qui ne sont
plus livrés, recopie ceux dont l'empreinte correspond encore à ce qui avait été posé, **laisse en
place** ceux qui ont été modifiés à la main et les nomme sur `stderr`. Un fichier laissé en place
garde l'empreinte de la version posée, donc `check` continue de le signaler tant qu'il diffère. Sur
un projet où Polype n'a jamais été installé, `update` se comporte comme `install`. `update` garde
le mode d'activation du projet : un projet activé par `init` reste à ses fichiers de projet, sans
copie des commandes, des subagents ni des skills.

Un projet activé par `init` qu'un `update` d'avant cette version a gonflé de ces copies (#73) se
répare avec `polype init .` : la pose retire les copies et enregistre le mode `init`.

Une copie identique au fichier livré n'est jamais une modification à la main : `update` la recopie
et enregistre son empreinte. Une pull request qui a actualisé `.polype/`, ou des copies de
`.claude/` commitées, ne laisse donc rien de bloqué. Le premier `update` après cette version migre :
sans `.claude/.polype-checksums`, il juge les copies sur les lignes `.claude/` de l'ancien
`.polype/checksums`, écrit le fichier local, retire ces lignes de `.polype/checksums` et le dit sur
`stderr`. Un checkout déjà bloqué avant la migration, dont les copies sont plus anciennes que les
empreintes commitées, se répare avec `polype install <projet>`.

### Une copie modifiée que Polype ne pose plus

Une copie est modifiée quand son empreinte enregistrée existe et diffère de son contenu. Quand
`init`, `install`, `update` ou `remove` ne posent plus une telle copie, ils la laissent en place,
octet pour octet, et la nomment sur `stderr` (ADR-0092) :

```
polype: modified, kept: <chemin>
```

Elle sort du manifeste et des deux fichiers d'empreintes : elle devient le fichier de la personne.
La pose suivante qui la livre à nouveau s'arrête dessus comme sur une collision ; `--set-aside` la
déplace en `<chemin>.before-polype`. `update` ne la compte pas dans « removed ». Si elle couvrait un
`<chemin>.before-polype`, celui-ci reste aussi, et la ligne nomme les deux chemins.

Une limite. Une copie sans empreinte enregistrée est supprimée comme avant : un clone frais, dont
les empreintes de `.claude/` sont hors de git (ADR-0087) ; git garde alors la modification.

La charge utile sous `~/.claude/polype/` suit une autre règle (ADR-0093) : une installation lancée
depuis elle livre tout ce qui s'y trouve, et une copie gardée en place y serait reposée. Un fichier
modifié de la charge utile que Polype ne livre plus part donc, octet pour octet, vers
`~/.claude/polype.kept/<chemin sous polype/>`, sort du manifeste et des empreintes, et `stderr` le
dit sur l'une de ces trois lignes :

```
polype: modified, moved out of the payload: <ancien> -> <nouveau>
polype: modified, already kept: <copie gardée>
polype: kept copy now shipped, removed: <copie gardée>
```

La deuxième vient quand `polype.kept/` tient déjà une copie de même contenu : le fichier de la
charge utile part sans rien écrire. Une copie gardée d'un autre contenu n'est jamais écrasée : la
commande s'arrête avant toute écriture, sort 1 et nomme les deux fichiers. La troisième vient quand
une pose ou une mise à jour livre au même chemin un fichier identique à la copie gardée : la
retouche est intégrée, la copie part, et les dossiers vidés de `polype.kept/` avec elle.

Deux arrêts gardent la copie dans la charge utile (ADR-0112) :

```
polype: <parent> is not a directory, so <chemin> cannot move to <copie gardée>; nothing moved, nothing written
polype: could not move <chemin> to <copie gardée>; it stays in the payload, nothing more written
```

Le premier vient avant toute écriture : un fichier occupe la place d'un dossier sur le chemin de la
copie gardée ; déplace ou renomme ce fichier, puis relance. Le second vient quand le déplacement
lui-même échoue en cours de route : la copie reste dans la charge utile, et ce qui a déjà été fait
reste fait ; libère le chemin de la copie gardée, puis relance la même commande.

## Après une mise à jour

Le gabarit des réglages gagne des lignes au fil des versions ; l'`AGENTS.local.md` d'un projet, lui,
ne bouge pas. `install`, `init` et `update` sur un projet nomment donc, sur `stderr`, chaque réglage
du gabarit que l'`AGENTS.local.md` du projet ne déclare pas, avec la valeur du gabarit, une ligne
par réglage :

```
missing setting: <Nom>: <valeur>
```

L'installeur n'écrit jamais ce fichier (ADR-0043) : c'est au projet de choisir ses valeurs. Un
projet servi par la pose globale voit cette liste quand `polype init <projet>` tourne après
`polype install --global`. `polype check <projet>` la redonne à la demande.

Pour chaque ligne : lis le tableau des valeurs de `.polype/templates/agents-local.md`, garde la
valeur proposée ou choisis-en une autre, puis ajoute chaque ligne à `AGENTS.local.md`, dans le bloc
où le gabarit la range. Ensuite relance `polype init <projet>` ou `polype update <projet>` pour que
`AGENTS.md` porte les nouvelles lignes, et committe `AGENTS.local.md` et `AGENTS.md` sur la branche
cible. D'ici là, une commande qui lit un réglage absent s'arrête en le nommant ; les réglages de
modèle de s59 (`Model strong`, `Model light`, `Light up to`) arrêtent ainsi toutes les commandes qui
délèguent à un subagent.

### Un projet en `Merge mode: local` qui a un remote

Depuis ADR-0080, `local` ne sert qu'à un dépôt sans remote. Sur un dépôt qui a un `origin`,
`/po-ship` et les commandes de cadrage s'arrêtent sur « `Merge mode: local` is only for a repository
without a remote (ADR-0080); set it to `pr`. ». Pour en sortir, mets `Merge mode: pr` dans
`AGENTS.local.md` ; une personne pousse une fois la branche cible vers `origin`, puisqu'aucun agent
ne la pousse ; sur GitHub, `gh` doit être connecté. Relance ensuite `polype update <projet>` ou
`polype init <projet>` pour que `AGENTS.md` suive.

## Lire un rapport `check`

`check` affiche la version installée, et dit si cet installeur en livre une autre. Il liste ensuite
`modified: <chemin>` pour chaque fichier posé dont le contenu a changé depuis, et
`missing: <chemin>` pour chaque fichier posé qui a disparu. Il sort **1** dès que l'une des deux
listes n'est pas vide, ou si le fichier `version` manque ; **0** quand tout est intact — il dit
alors combien de fichiers sont installés et ne nomme rien. Sans `manifest`, il sort 1 : rien n'est
installé. En `--global`, les chemins sont relatifs à `~/.claude`, charge utile (`polype/bin/`,
`polype/method/`) comprise. Sur un projet, `check` liste enfin les mêmes lignes `missing setting:`
que la mise à jour ; elles ne changent pas son code de sortie. En `--global` comme sur un projet,
`check` audite enfin le binaire `po` d'après son relevé `po.sum` :

| Ligne | Cas | Sortie |
| --- | --- | --- |
| `po missing: <chemin>` | le binaire manque | inchangée |
| `po not verified: <chemin> …` | pas de somme relevée : `po` posé avant s171 | inchangée |
| `po modified: <chemin> (sha256 …, laid as …)` | ce n'est plus le binaire posé | **1** |
| `po version differs: <chemin> is <x>, …` | `po` d'une autre version que le projet | inchangée |

`po not verified` disparaît au prochain `update`, qui relève la somme. `po version differs` compare
au `.polype/version` du projet (`this project is <y>`), ou de la pose globale en `--global`
(`this install is <y>`).

`check` compare chaque copie aux empreintes enregistrées et rien d'autre : il n'applique pas la
règle « identique au fichier livré » de `update`. Dans un projet qui commite `.claude/`, les copies
actualisées par une pull request tirée sur ce checkout restent donc listées `modified:` tant que
`update` n'a pas tourné ; c'est `update` qui les reconnaît intactes et réécrit
`.claude/.polype-checksums`.

## Ce que `remove` garde

`remove --global` déplace d'abord vers `~/.claude/polype.kept/` chaque fichier modifié de la charge
utile, encore livré ou non (ADR-0093), puis supprime les fichiers du manifeste et
`~/.claude/polype/` en entier, et élague les répertoires devenus vides **sous**
`~/.claude/commands/`, `~/.claude/agents/` et `~/.claude/skills/` — jamais ces trois-là, jamais
`~/.claude`, jamais un répertoire que Polype n'a pas créé. Il laisse `polype.kept/` en place et le
dit : `polype: kept copies left in <racine>/polype.kept`. Avant toute écriture, il s'arrête en
**1** sur un fichier de la charge utile absent du manifeste et de `payload.sums`, et le nomme, au
lieu de l'emporter (ADR-0095). Le `<chemin>.before-polype` d'un chemin du manifeste revient à sa
place une fois la charge utile partie. Sans `payload.sums`, `remove` le dit et se fie au seul
manifeste ; `check --global` le dit aussi.

Le binaire `po` part avec `~/.claude/polype/`. `remove <projet>` n'y touche pas : il sert les
autres projets de la machine.

Un `remove --global` qui s'arrête en cours de route remet chaque `<chemin>.before-polype` qu'il
tenait dans `~/.claude/.polype-restore.<pid>/` là où il était avant la commande : à
`<chemin>.before-polype` tant que la charge utile existe, à `<chemin>` une fois partie, et le dit
(`polype: put back: <chemin>`). Il n'écrase rien : un fichier qu'il ne peut pas remettre reste dans
ce dossier, nommé sur une ligne `polype: still held in <dossier>: <fichier>` (ADR-0112). Un arrêt
par signal (`kill -9`) ne passe pas par là : le dossier peut alors rester, sans être nommé.

`remove <projet>` supprime les fichiers du manifeste, les fichiers d'état
(`.claude/.polype-checksums` compris), puis les répertoires `.claude/` et `.polype/` devenus vides.
Il se contente de retirer l'ancienne ligne `@AGENTS.md` de `CLAUDE.md`, sans rien déplacer dans
`AGENTS.local.md`, supprime `AGENTS.md` seulement s'il porte le marqueur d'assemblage, et remet
`AGENTS.md.before-polype` à sa place s'il existe. Il ne rend `core.hooksPath` à git que si ce
réglage vaut `.polype/hooks`.

`remove <projet>` retire aussi le hook `SessionStart` de `.claude/settings.json` (avec `jq`). Sans
`jq`, il laisse le fichier tel quel et, si l'entrée y est, prévient qu'elle lance encore
`.polype/hooks/po-session.sh`, que `remove` vient de supprimer : retire-la à la main. Si plus rien
d'autre n'y reste, le fichier est supprimé, puis `.claude/` s'il est vide — y compris quand le
fichier ne contenait que `{}` avant la pose : `remove` ne sait pas distinguer ce cas d'un fichier
vidé par lui.

Restent intacts : `AGENTS.local.md`, `docs/`, le `.gitignore` (les lignes ajoutées y restent —
un worktree encore en place ne doit pas se retrouver suivi, ni un `.claude/settings.local.json`),
les décisions de la boîte (`Decision inbox`), le `.claude/settings.local.json` et son modèle, et
tout fichier que le projet a ajouté
sous `.claude/`, y compris ses propres commandes, ainsi que chaque copie modifiée à la main, nommée
`modified, kept:` sur `stderr` (ADR-0092).
