# Bridgeplay for Sequoia : journal du fork

Ce document explique tout ce qui a été fait dans ce fork, pourquoi, et comment le reconstruire et le
publier. Le détail technique de chaque brique reste dans sa doc (liens plus bas).

Chaîne des projets : **Bridgeplay for Sequoia** (ce dépôt, VHSMODDING/Bridgeplay-for-Sequoia) est un
fork de **Bridgeplay** (raymondchins/Bridgeplay), lui-même un fork de **NotProton**
(NotProtonNot/NotProton). Pas de fusion prévue vers l'amont.

## 1. Ce qui a été changé

### Faire tourner Bridgeplay sur macOS 15 Sequoia

- Minimum système à 15.0 partout : l'app, l'assistant d'installation, les vérifications de build et
  les scripts d'installation.
- `FreeEngineWinecx.isSupported = true` : le moteur WineCX (dappermint/winecx-gptk, Wine 11.17) est
  compilé avec `minos 26.0`, mais dyld ne vérifie pas cette valeur pour les bibliothèques. Le moteur
  se télécharge, s'installe et tourne sur Sequoia tel que publié.
- D3DMetal (Game Porting Toolkit 4.0 beta 3) marche sur Sequoia. Test : Age of Empires II DE,
  première fenêtre à 23 s, première image à 44 s.
- Détails : [SEQUOIA.md](SEQUOIA.md).

### Mises à jour, rapports et crédits pointent vers ce fork

- Sparkle : `SUFeedURL` = `https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/releases/latest/download/appcast.xml`,
  avec une **nouvelle clé EdDSA** propre au fork (`SUPublicEDKey` dans `app/Info.plist`). La clé
  privée est dans le trousseau de session ; une sauvegarde existe hors du dépôt
  (`SPARKLE-PRIVATE-KEY-BACKUP.txt`, à côté du dossier du dépôt). **Ne jamais la publier ni la
  committer.** La perdre empêche toute mise à jour des apps déjà installées.
- L'ancienne clé de l'amont reste seulement pour vérifier les composants graphiques signés par
  l'amont (`InstallerRelease.encodedComponentsSigningKey`).
- Rapports de jeu et de bug : pas de serveur relais, donc l'app ouvre une issue GitHub préremplie sur
  ce fork (`GitHubIssue.gameReport`, modèles dans `.github/ISSUE_TEMPLATE`). Le partage automatique
  est masqué.
- À propos, Réglages et barre latérale : « Bridgeplay for Sequoia », fork de Bridgeplay, lui-même
  fork de NotProton, avec les liens.

### Moteurs graphiques

| Choix par jeu | Ce qui tourne | Pour quoi |
|---|---|---|
| `d3dmetal` | D3DMetal d'Apple (GPTK 4.0b3) | DirectX 11 et 12, par défaut sur WineCX |
| `dxmt` | **DXMT 0.81** (release officielle de 3Shain, cible macOS 15) | DirectX 10 et 11 sur Metal |
| `dxvk` | **DXVK 3.2.1** de MetalVulkan 9.2, avec son MoltenVK 1.4.3 | DirectX 8, 9, 10 et 11 sur Vulkan (WineCX 11.17 et 11.23) |
| `wined3d` | Direct3D de Wine (OpenGL) | dernier recours, pas sur un moteur avec D3DMetal |
| `DGVOODOO=1` (en plus) | **dgVoodoo2** de l'utilisateur, au-dessus de DXMT ou D3DMetal | vieux jeux DirectX 8 et 9, DirectDraw, Glide |

**DXMT 0.81.** `FreeEngine.dxmt` télécharge `dxmt-v0.81.tar.gz` depuis la release officielle. Les
DLL D3D sont épinglées telles que publiées et après retrait du marqueur « Wine builtin DLL » (voir
[DXMT.md](DXMT.md)).

**DXVK 3.2.1.** MoltenVK officiel n'a pas les correctifs dont DXVK 3 a besoin ; MetalVulkan
(metalsharp) fournit DXVK et un MoltenVK corrigé, compilé pour macOS 15. Comment c'est branché :

- Les fichiers d'origine sont en `.tar.zst`, que le `tar` de macOS ne sait pas ouvrir. Ils sont donc
  republiés sans modification en `.tar.gz` sur la release `dxvk-metalvulkan-v9.2` de ce fork
  (licences zlib et Apache 2.0 incluses). Cette release n'est pas marquée « latest ».
- `FreeEngine.dxvkMetalVulkan` épingle chaque fichier. WineCX 11.17 et 11.23 le téléchargent à
  l'installation du moteur (`WinecxRelease.dxvkDownload`) et le posent dans
  `lib/notproton-backends/dxvk/`. WineCX 11.15 et le moteur WineHQ gardent DXVK 1.10.3.
- Le win32u de WineCX charge `CX_LIBVULKAN` à la place de son `libMoltenVK.dylib` quand
  `CX_ACTIVE_GRAPHICS_BACKEND=wined3d`, variable qu'il ne lit nulle part ailleurs (vérifié dans son
  code machine). Le script de lancement règle ces deux variables **seulement** pour le choix `dxvk`
  (`use_backend_moltenvk` dans `dylib/feats/compat_run.sh`). Les autres jeux gardent le MoltenVK du
  moteur.
- Le module `metalvulkan.dll` de MetalVulkan (AGPL) n'est pas utilisé : DXVK le charge seulement
  s'il est présent, sinon il passe par le Vulkan de Wine.
- Le shim Rockstar (GTA V) donne la `dxgi` du backend DXVK quand celui-ci en a une, pour ne jamais
  mélanger deux versions de DXVK.
- `ddraw` (d7vk) n'est pas inclus : il demande d'installer le `ddraw` de Wine sous un autre nom.

**dgVoodoo2.** Son readme interdit de l'intégrer dans un lanceur. Bridgeplay ne le contient donc pas
et ne le télécharge pas :

- Réglages › dgVoodoo2 › « Download dgVoodoo2… » ouvre la page officielle. L'app surveille ensuite
  le dossier Téléchargements (le zip, ou le dossier que Safari décompresse) pendant 15 minutes.
  « Install from Downloads » le fait à la demande.
- `DgVoodoo.install` vérifie chaque fichier contre les empreintes d'une version connue (2.87.6
  aujourd'hui), copie les DLL en minuscules dans `~/Library/Application Support/bridgeplay/dgvoodoo/`,
  écrit le `dgVoodoo.conf` d'origine avec trois changements (sortie Direct3D 11 niveau 11.0, aucun
  filigrane), puis le pose dans chaque moteur (`lib/notproton-backends/dgvoodoo/`) et dans chaque
  copie de moteur sous `runners/crossover-*/CrossOver/`, d'où les jeux tournent vraiment (oubli
  corrigé en 0.7.80). Un moteur réinstallé le récupère, et l'ouverture des Réglages le repose.
- Par jeu : l'entrée « dgVoodoo2 » de la liste Graphics dans les réglages Bridgeplay du jeu dans
  Steam, à côté de D3DMetal, DXMT, DXVK et WineD3D, pour pouvoir tout essayer au même endroit
  (`dylib/feats/webpatch.c`, test `dylib/tests/panel-behavior/dgvoodoo.js`). Elle écrit
  `BRIDGEPLAY_DGVOODOO=1` avec D3DMetal (DXMT sous FEX) ; choisir une autre entrée l'enlève.
  Marche aussi avec `BRIDGEPLAY_DGVOODOO=1` dans les options de lancement Steam, ou `DGVOODOO=1`
  dans le fichier de réglages du jeu. Le script copie `d3d8`, `d3d9`, `ddraw`, `d3dimm` et Glide dans le
  préfixe en natifs, et met le conf dans `AppData\Roaming\dgVoodoo` s'il n'y en a pas déjà un
  modifié par le joueur. Ignoré avec `dxvk`.
- Nouvelle version de dgVoodoo2 : ajouter une entrée à `DgVoodoo.known` avec les empreintes de ses
  fichiers.

### Choisir le moteur par jeu dans Steam

- Moteur (WineCX, WineHQ, CrossOver) : Propriétés du jeu › Compatibilité.
- Rendu : liste Graphics des réglages Bridgeplay du jeu (Propriétés › Bridgeplay) : Automatic,
  D3DMetal, DXMT, DXVK, WineD3D, dgVoodoo2. Ou `BRIDGEPLAY_BACKEND=dxmt` (ou `dxvk`, `d3dmetal`,
  `wined3d`) dans les options de lancement, ou `BACKEND=` dans
  `~/Library/Application Support/bridgeplay/gamefixes/<appid>.conf`. Voir [GAMEFIXES.md](GAMEFIXES.md).
- Ce menu vient de `notproton.dylib`, chargé dans Steam. Après une mise à jour de Bridgeplay qui
  le change, il faut **quitter Steam** (⌘Q) : l'app remplace la dylib seulement Steam fermé
  (« Steam patch is outdated; waiting for Steam and games to close » dans `app.log`), puis
  relancer Steam.

## 2. Construire sur ce Mac

Particularités de la machine de développement :

- Xcode est installé sous `/Applications/Xcode SDK 27.app` (Xcode 26.3 avec le SDK 27). Toujours
  exporter `DEVELOPER_DIR="/Applications/Xcode SDK 27.app/Contents/Developer"`.
- L'espace dans ce chemin casse le `make` de macOS : utiliser le GNU make de Homebrew en tête du
  `PATH`. Homebrew est dans `/opt/homebrew` (`cmake mingw-w64 fontforge gpatch bison flex make
  shellcheck`).

```sh
export DEVELOPER_DIR="/Applications/Xcode SDK 27.app/Contents/Developer"
export PATH="/opt/homebrew/opt/make/libexec/gnubin:/opt/homebrew/opt/bison/bin:/opt/homebrew/opt/flex/bin:/opt/homebrew/opt/gpatch/libexec/gnubin:/opt/homebrew/bin:$PATH"
scripts/build-local.sh          # build complet la première fois (environ 10 minutes)
make -j8 all && make app-payload && make app   # ensuite : dylib, charge utile, app -> out/Bridgeplay.app
```

- **Icône :** l'`actool` de Xcode 26.3 ne lit pas le format d'icône généré pour Xcode 27
  (« The data couldn't be read because it isn't in the correct format »). Contournement : copier
  `Assets.car` et `Bridgeplay.icns` d'une app Bridgeplay officielle dans `out/icon/`, puis
  `touch out/icon/Assets.car`. C'est la même icône.
- **Tests Swift :** `swift test` ne marche pas avec cette chaîne d'outils. Construire avec
  `swift build --build-tests` dans `app/`, puis lancer `swiftpm-testing-helper` (dans la chaîne
  swift.org de `~/Library/Developer/Toolchains`) avec
  `DYLD_FRAMEWORK_PATH=".build/debug:.build/debug/PackageFrameworks:$X/Library/Frameworks"` et
  `DYLD_LIBRARY_PATH="$X/usr/lib:$T/testing:$T"` (X = `Platforms/MacOSX.platform/Developer` de
  Xcode, T = `usr/lib/swift/macosx` de la chaîne), `--testing-library swift-testing --filter <suite>`.
  `NOTPROTON_OFFLINE=1` évite les téléchargements. Une partie de la suite complète échoue de la
  même façon sur l'amont (environnement de cette machine), sans lien avec le fork.
- **Script de lancement :** `make runcheck scriptcheck gamefixescheck envcheck envpasscheck
  settingscheck`.
- **Menu Steam :** `make panel-behavior` (il faut Node, `brew install node`).
- `make l10ncheck` demande un build xcodebuild que cette machine ne fait pas : vérifier les quatre
  langues (en, it, ru, zh-Hans) de chaque nouvelle chaîne à la main.
- **gh :** `brew install gh` (compte VHSMODDING déjà connecté, jeton dans le trousseau), donc
  `GH=/opt/homebrew/bin/gh`. Pousser avec
  `git -c credential.helper= -c "credential.helper=!$GH auth git-credential" push origin main`.

## 3. Publier une version

1. `sh scripts/bump-version.sh patch --highest-build <dernier build publié>` puis commit
   `chore(release): X.Y.Z`. Le numéro de build doit augmenter : c'est lui que Sparkle compare.
2. Construire `out/Bridgeplay.app` (section 2).
3. `GH=<chemin de gh> scripts/release-sequoia.sh --dry-run`, puis sans `--dry-run`. Le script
   vérifie l'app (flux, minimum 15.0, clé du trousseau égale à `SUPublicEDKey`, signature), crée le
   zip, l'appcast signé et le DMG, puis publie la release `vX.Y.Z-sequoia.<build>` marquée
   « latest » avec les trois fichiers.
4. Les apps déjà installées voient la mise à jour sous 24 h, ou tout de suite avec « Rechercher les
   mises à jour ».

Versions publiées : 0.7.77 (build 94), 0.7.78 (95, DXVK 3.2.1), 0.7.79 (96, dgVoodoo2), 0.7.80 (97,
dgVoodoo2 posé dans les copies de moteur), 0.7.81 (98, dgVoodoo2 dans la liste Graphics).

Composants hébergés à part (pas « latest ») : `dxvk-metalvulkan-v9.2`. Un nouveau composant se publie
avec `gh release create <tag> --latest=false`, puis on épingle son sha256 dans le code.

Règles du dépôt : commits au format Conventional Commits, signés « Yohan », pas de tiret cadratin
dans les textes.

## 4. Ce qui reste à vérifier

- DXVK 3.2.1 sous WineCX n'a pas encore fait tourner de vrai jeu. À essayer sur un jeu DirectX 9.
- dgVoodoo2 n'a jamais été essayé sous Wine sur Mac. À essayer sur un vieux jeu DirectX 8 ou
  DirectDraw, avec DXMT.
- WineCX 11.23 (option dans l'app) n'a pas été testé sur Sequoia.
