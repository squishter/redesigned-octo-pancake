# More rigged animals: sourcing notes

Reviewed 2026-11-28, looking for free rigged animals with distinctive
silhouettes. Birds are in [BIRD_SOURCES.md](BIRD_SOURCES.md).

## Added

- **Quaternius Animated Dinosaur Pack (CC0):** T. rex, velociraptor,
  parasaurolophus, stegosaurus, triceratops, apatosaurus. About 2,000-3,000
  triangles, material colors, clips Idle/Walk/Run/Jump/Attack/Death. The
  quaternius.com page links a Google Drive folder that refused downloads
  ("quota exceeded"); the same pack downloads from
  https://quaternius.itch.io/animated-lowpoly-dinosaurs (free; the download
  page posts to `/<slug>/file/<upload_id>?source=game_download` with the page's
  CSRF token, and the file comes from an `itchio-mirror.*.r2.cloudflarestorage.com`
  host). `convert_fbx.gd` converts the pack's FBX files with Godot's importer.
- **Rabbit by Snabisch (CC0, OpenGameArt "rabbit-0"):** 2,642 triangles,
  material colors, clips Basic/Guarding/Running/Jump/Sitting. From the
  cc0-monsters mirror's GLB, with its shadow card removed.

## Checked and skipped

- **planeta-elefante (Sketchfab):** a large CC-BY-labelled catalog of
  multi-clip animals (giraffe, crocodile, penguin, dromedary, gorilla...), but
  it includes obvious game rips (Zoo Tycoon 2, Ice Age characters). The labels
  can't be trusted, so none of it was used.
- **Lemur (farrer, CC0):** a cartoon that stands upright like a person.
- **Deer female / old deer male (Snabisch, CC0):** good realistic deer, but
  deer are already in the roster. Each carries a black shadow card to drop.
- **Butterfly (Zuxal, CC0, 240 triangles, Flying/Sitting clips):** flat but a
  distinctive shape; a possible later addition (its texture is in the zip).
- **Whale (looneybits, CC0):** 123 triangles, too crude.

- **Sketchfab CC-BY (downloaded with an API token):** African penguin
  (majorgalah, 8 clips), flamingo and seahorse (kenchoo, credited rebuilds of
  SAVIA_Colombia's and all of life's models), giraffe (BlueMesh).
  `prepare_sketchfab.py` packages them.

## Sketchfab leads checked (downloaded with the token)

All CC Attribution, downloadable and rigged (search API, 2026-11-28):

| Model | Creator | Triangles | Clips | uid |
| --- | --- | ---: | ---: | --- |
| African penguin | majorgalah | 4,124 | 8 | 9e59070815fe451d93398e2ebdb9bb92 |
| Penguin | Mehrus | 3,408 | 5 | 2c079bc491fb4bb4942c0f87927f8d87 |
| Flamingosf | kenchoo | 13,588 | 1 | 1e3177972173413c9533f59395bd4910 |
| Giraffe | BlueMesh | 3,932 | 1 | 522c042aad9f4348a74c2985ec3f99f9 |
| Camel | E.A.Cornell | 25,914 | 3 | 99af7daa5baf450ea7b809937937e6d5 |
| Owl | smart1llc | 3,394 | 1 | ff30f2fdb2644f19ab6de5a3a3989e48 |
| Parrot rebuilt | kenchoo | 2,162 | 1 | adf292ed43964e229bf75d58ae750388 |
| Hammerhead shark | kenchoo | 6,796 | 1 | 1bb18da3050843f687de6753fb31b7c5 |
| Seahorse | kenchoo | 27,952 | 1 | a803bd39df534becb587453c27a0a9a9 |
| Mamenchisaurus | kenchoo | 17,918 | 1 | 69ce84f35719434faec32d1890ac0c31 |

Added: African penguin, flamingo, giraffe, seahorse. Skipped: Mehrus' penguin
(cartoony, belly-sliding), the camel (wears a striped saddle blanket; its
noisy texture breaks into specks), the owl (one messy flight clip), the
parrot (one landing clip, awkward orientation; a possible later addition),
Mamenchisaurus (another long-necked sauropod), and the hammerhead (a rebuild
of a WildMesh model, whose license reports conflict).

## Unreachable

- poly.pizza sits behind a Cloudflare browser challenge.
