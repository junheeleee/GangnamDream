# Gangnam Dream IP Visual Identity

> [정본] 이 문서의 담당 범위에 한한다. 출시 결정·실행 우선순위는 [DECISIONS](DECISIONS.md)와 [실행 큐](CODEX_QUEUE.md).

Updated: 2026-10-30 (current Steam capsule contract; master unchanged)

## Why This Exists

Gangnam Dream currently has atmosphere, readable portraits, and many story assets, but it does not yet have one image that a player can recall after closing the game. The rooftop key art sells isolation; it does not sell the cast. The start menu sells rules and save slots; it does not sell desire, danger, or attachment.

This document sits above `GANGNAM_INK_ART_DIRECTION.md`. Gangnam Ink is the film stock. This document defines what must be photographed through it.

The commercial test is simple:

- Can a player identify the game from one cropped face, one prop, or one window frame?
- Can a fan describe why they prefer Jiyeon, Daeun, Jaehyuk, or Sangchul without quoting a stat bonus?
- Can Minjun be recognized in Gray, White, and Black without changing him into three different people?
- Would a character stand, postcard, pin, or lenticular print still make sense without the game UI around it?

If the answer is no, adding more backgrounds or event portraits does not solve the problem.

## Core Image: A Life Seen Through Glass

The recurring visual symbol is **glass that separates Minjun from the life he wants and reflects the person he is becoming**.

- The tiny frosted goshiwon window is the beginning.
- Subway doors, office partitions, cafe windows, investment screens, Jiyeon's car windows, and Gangnam towers repeat the same shape at different social levels.
- Reflections reveal Minjun. They do not display a morality score.
- Gray reflection: tired, unresolved, almost colorless.
- White reflection: clear face, visible people behind him, clean air and readable distance.
- Black reflection: successful silhouette, swallowed facial detail, money and metal remain unnaturally sharp.

This is the game's signature, not a decorative filter. Use it in the title key art, chapter cards, ending recaps, Steam capsules, gallery frames, and merchandise.

## Flagship Cast

Only these six characters lead launch branding. Supporting characters remain important in play, but adding everyone to key art weakens recognition.

| Character | Desire / contradiction | Locked silhouette | Signature material | Owned prop | Audio motif |
|---|---|---|---|---|---|
| **Kim Minjun** | Wants a different life without knowing what may remain of him | Lean shoulders, uneven black fringe, worn black crewneck in private life | Concrete gray / reflected glass | Folded account statement showing the starting balance, never a luxury prop at launch | Four-note theme that can clear, distort, or hollow out |
| **Han Jiyeon** | Offers the fastest path upward while refusing to be merely a guide | Long one-sided black waves, sharp eyes, ivory tailoring over black | Ivory lacquer / black automotive glass / fine gold geometry | Unbranded black luxury-car key and angular earring | Cool piano interval with a held unresolved note |
| **Kim Daeun** | Has little to spare but notices what other people need | Short layered bob, fixed side hair clip, navy work line under beige knit | Warm paper / convenience-store fluorescent light / faded blue stripe | Handwritten post-it and the same hair clip in every outfit | Close felt piano and soft room tone, never cute chimes |
| **Choi Jaehyuk** | His kindness may be sincere and useful at the same time | Swept hair, open black collar, smile that survives bad news | Camera flash / black mirror / wet bar table | Pocha photograph with a darkened second reading | Dry finger snap or shutter transient over Minjun's motif |
| **Im Sangchul** | The hand offering a ladder may be the hand that built the trap | Salt-and-pepper sweep, patterned shirt, dark jacket, practiced half-smile | Worn leather / business-card stock / smoke-dark private room | Business card with handwritten number | Low brushed rhythm and one muted brass breath |
| **Father** | Shame makes him withdraw from the son he is trying to protect | Narrow older frame, faded blue work jacket, plaid collar | Faded workwear / old paper / weak phone light | 23-second call screen and debt records | Bare room tone with the four-note theme missing its last note |

### Character Gate

Every flagship character asset must pass all five gates:

1. **64 px silhouette:** hair, shoulders, and clothing block remain distinguishable.
2. **Prop ownership:** the signature object cannot be reassigned to another lead.
3. **Expression grammar:** the same emotional beat is performed differently by each character.
4. **Scene ownership:** at least one launch/demo scene could not be transferred to another character without collapsing.
5. **Outfit continuity:** portrait, CG, gallery thumbnail, and promotional crop agree on the scene outfit.

Conventional attractiveness is not enough. A beautiful face without owned behavior, silhouette, and material language remains generic.

## Heroine Polarity

Jiyeon and Daeun are not difficulty options and not a rich/poor reskin.

- **Jiyeon** occupies reflective, controlled spaces. She usually holds the stronger line of sight, enters with negative space around her, and reveals warmth through a brief break in posture.
- **Daeun** occupies handled, lived-in spaces. Her gestures touch small objects and practical needs; warmth is direct, while hurt appears as reduced eye contact rather than glamour lighting.
- Jiyeon's visual question is: "How much of this was calculated?"
- Daeun's visual question is: "When did this ordinary kindness become irreplaceable?"

Their colors remain restrained. Character identity comes from material, silhouette, staging, and sound rather than assigning one woman blue and the other orange.

## Minjun Is The Collectible Transformation

Minjun must stop reading as an empty male player insert. He is one consistent person whose face, posture, and surroundings accumulate the player's choices.

- **Gray:** centered but slightly closed posture; eye line avoids the horizon; matte crewneck; concrete reflection.
- **White:** same clothes and face where context permits; shoulders open; eyes meet another person; reflections include human presence; texture becomes clear, not golden.
- **Black:** expensive clothing only when earned by context; still the same hairline and facial proportions; posture becomes controlled; eyes stop searching; glass reflection loses facial detail.

The preferred merchandise object is a three-state lenticular portrait or triptych, not three unrelated costume variants.

## Title Key Art Contract

The launch image must be character-led and readable at Steam capsule scale.

### Composition

- 16:9 textless master, 1920x1080 minimum.
- Minjun in the foreground, face visible in a dark window reflection. Do not use only a back view.
- Jiyeon belongs to the cold Gangnam/car-glass side of the same physical composition.
- Daeun belongs to the lived-in convenience-store/window-light side.
- Gangnam exists beyond the glass as pressure, not as a tourism skyline.
- Father may appear only as a faint secondary reflection or owned prop, never as a sixth floating head.
- Leave a stable logo/menu safe zone on the left third and face-safe crops for current 1232x706 main and 920x430 header capsules. The 462x174 small capsule may foreground Minjun alone with a larger title. The 748x896 vertical layout must preserve cast identities and use a separate title-safe area rather than blindly center-cropping the wide master.

### Forbidden

- A row of floating portrait busts.
- Generic blue-and-gold city wallpaper.
- Gold skyline integrated into the title.
- Back-facing Minjun as the only human signal.
- Heroine fan service unrelated to class, danger, or intimacy.
- Showing White and Black outcomes as an explicit morality-choice tutorial.

### Locked Production Inputs

The launch key art is an identity-preserving composition job. These files are
the canonical source images, not loose mood references:

| Role | Canonical source | Identity invariants |
|---|---|---|
| Minjun | `assets/characters/main_character_unemployed.png` | Same 33-year-old face, uneven short fringe, lean shoulders, worn black crewneck |
| Daeun | `assets/characters/npc_romantic_interest.png` | Same adult face, short layered bob, left hair clip, beige knit over navy work shirt |
| Jiyeon | `assets/characters/npc_mentor.png` | Same 31-year-old face, long one-sided waves, ivory tailoring over black, angular earrings |
| Low-status origin | `assets/cg/start.png` | Tight goshiwon scale and worn material language; never enlarge the room into a studio apartment |
| Status pressure | `assets/backgrounds/gangnam_night_street.png` | Wet Seoul glass, compressed commercial light, no postcard skyline |

The generated master contains no title, logo, UI, readable brand, vehicle
badge, watermark, or moral-route label. Typography is owned by the game and is
composited after art approval.

### Acceptance Matrix

A candidate is production-ready only when all rows pass:

| Gate | 1920x1080 master | 1232x706 main capsule | 920x430 header | 462x174 small capsule |
|---|---|---|---|---|
| Minjun recognition | Face and reflected face agree | Face reads before skyline | Silhouette and eyes survive | Silhouette remains the primary human signal |
| Heroine polarity | Both women occupy distinct material worlds | Hair and clothing blocks stay separate | At least one heroine plus Minjun survives | Do not force three tiny floating heads |
| Premise | Origin, pressure, and two human paths share one physical scene | Conflict reads without body copy | Status pressure reads without tourism | Image remains unique without text |
| Safe area | Left 32% has low-detail title contrast | No face under logo | No face under compact lockup | One clean high-contrast title edge |
| Style | Gangnam Ink matte print and restrained color | No glossy AI skin | No random micro-detail noise | No mud-black collapse |

Rejected candidates stay versioned and disconnected from runtime. A candidate
must not replace an existing asset merely because it is newer.

Approved launch master: `assets/keyart/gangnam_dream_keyart_cast_v1.png`.
Its bytes are preserved. Current Steam sizes and native crop/title rectangles
are owned by `tools/steam_capsules.json`, rendered with
`tools/SteamCapsuleExport.tscn` and admitted through `tools/steam_capsule_export.py`.
The shared local wordmark receives an empty subtitle: capsules contain only the
game title, not genre text, reviews or promotional copy. The native layout must
reject a wordmark whose actual minimum size exceeds its declared face-safe box.
The vertical preparation keeps the three cast members in an art band and the
title below; its final composition must still be judged after actual rendering.

The old `KeyArtExport.tscn`, versioned `*_v2.png` and their unversioned copies are
historical 616x353/460x215/231x87 evidence, not current upload-ready files. Do not
overwrite them to fabricate an updated approval. New output stays in a fresh
external directory. Source checks and synthetic PNG tests establish contracts,
not Godot compilation, rendered faces/title quality, publication or release.
Apply the matrix above at native size and inspect small-capsule reductions at
120x45 and 184x69. The vertical image must pass the same face/identity/material
rules and keep its title clear of all faces. No current render is implied here.

## Wordmark Contract

The current gold skyline logo is a concept asset, not production identity.

- Build a custom squared Hangul wordmark from the proportions of a goshiwon window and a high-rise facade.
- Keep one imperfect or interrupted horizontal stroke to suggest a life that does not align cleanly.
- Primary wordmark is pale concrete on dark glass. Black and light monochrome variants are required.
- English `GANGNAM DREAM` is a compact secondary lockup, not a larger separate brand.
- No coin, crown, stock arrow, luxury-car badge, or gold gradient.
- The wordmark must remain readable in the current 462x174 capsule and its 120x45/184x69 reductions, and as a monochrome enamel-pin silhouette. Historical 231x87 proof remains historical.

## Start Screen Contract

The first interactive screen is a poster, not a dashboard.

- Full-bleed title key art with restrained parallax, rain/reflection movement, and a 6-10 second idle breath.
- Wordmark plus one short non-spoiler premise line.
- One vertical command rail: Continue, New Story, Records/Load, Options, Quit.
- Save slots, run statistics, ending counts, achievements, difficulty, and run theme live one layer deeper.
- Controller focus moves on a single axis. Confirm/cancel glyphs follow the connected controller.
- No panel may cover a flagship face.
- Start-menu music introduces Minjun's four-note motif before adding rhythm or status texture.

## Fandom Surfaces

Do not add a generic affection gallery and call the problem solved. Build repeatable character ownership:

- Relationship screen uses each lead's material and prop as a frame accent.
- Milestone CG gallery is organized by person and remembered object, not event ID.
- Character-specific UI confirmation sounds use the same audio motif as their scenes.
- Demo must contain at least one irresistible unresolved beat for Jiyeon, Daeun, Jaehyuk, and the father spine.
- Promotional crops show eyes, gestures, and owned objects. Avoid mood-only empty backgrounds.
- Optional profile cards unlock through remembered details, not encyclopedia exposition.

## Production Order

1. Lock the title key-art sketch and wordmark in grayscale.
2. Rebuild StartMenu around the poster composition before producing more generic backgrounds.
3. Create one identity sheet per flagship character: front/three-quarter silhouette, three expressions, prop, material, scene crop.
4. Audit demo CGs against the six character gates.
5. Extend owned materials into Relationship, Gallery, chapter cards, and audio leitmotifs.
6. Produce Steam capsule crops and merchandise mock tests only after the in-game title screen passes.
