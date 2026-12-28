# Audio Source Ledger

Updated: 2026-12-28

## Release Rule

Every shipping sound must originate from an actual field/object recording or a
recorded real-instrument sample. Editing, layering, looping, resampling, pitch
shifting, EQ, compression, reverb, and loudness normalization are allowed.
Oscillators, generated noise, code-built waveforms, and runtime synthesized
fallbacks are prohibited.

The per-file source of truth is
`assets/audio/AUDIO_SOURCE_MANIFEST.json`. It records all 172 output paths,
source pack and original filename, source SHA-256, output SHA-256, license, and
edit history. Raw third-party libraries remain outside the repository.

## Inventory

| Class | Count | Source palette |
|---|---:|---|
| BGM | 32 | Original scores rendered from recorded Yamaha C5 and cello section samples |
| Ambience | 51 | Field-recorded rooms, weather, transport, city, water, crowds, and machinery |
| SFX | 89 | Recorded paper, cloth, doors, controls, phone, keyboard, cards, chips, dice, vehicles, crowds, and acoustic stingers |
| **Total** | **172** | **172 recording/sample-backed assets; 0 synthesized assets** |

## Libraries

| Library | Provider/author | License | Primary use |
|---|---|---|---|
| Steps (slipper on tiling) [0179] | BigSoundBank / Joseph SARDIN | CC0 1.0 | Two steps, a turn, and the run to the noodle shop |
| GDC 2026 Game Audio Bundle | Sonniss and participating recordists | Sonniss GDC Bundle License | Modern ambience, transport, weather, mechanisms, crowd, paper, casino, fireworks |
| Owlish Media Sound Effects | OwlishMedia | CC0 1.0 | Clock, cloth, footsteps, paper, phone, water, small impacts |
| Casino Audio 1.1 | Kenney Vleugels | CC0 1.0 | Cards, chips, dice |
| Horse Gallop on Different Surfaces | D4XX (`ground.mp3`; pack curated by congusbongus) | CC0 1.0 for the used file; pack has mixed per-file licenses | Racetrack hoof cycle |
| Salamander Grand Piano V3 | Alexander Holm | CC BY 3.0 | Piano voices in scores and stingers |
| VS Chamber Orchestra Community Edition | Versilian Studios, Sam Gossner and Simon Dalzell | CC0 1.0 | Bowed cello in the notebook score, reprise and loss sting |
| Keyboard Soundpack #1 | unicaegames | CC0 1.0 | Human typing and key presses |
| Storm & Siren | TinyWorlds | CC0 1.0 | Civil-defense/storm siren |
| Crash Collision | qubodup | CC0 1.0 | Bicycle collision impact layer |
| Thirteen scene-specific Freesound recordings | Eirikr, unreadpages, giovannapaludetto, DylanTheFish, aghirlandaio, takecoins, cMilan, ecfike, mzui, JohnsonBrandEditing, Pfannkuchn, Kinoton, LG | CC0 1.0 | Barcode scanner, bus, wedding, casino, slot, roulette, apartment, office, convenience store, gym, hospital, and public announcement chime |

The manifest identifies 28 source records. Each take has its own author, sound page,
source hash, and edit history in the machine-readable manifest.

Required and voluntary credits are in
`assets/audio/AUDIO_THIRD_PARTY_NOTICES.md`.

## Build And Audit

```bash
python3 tools/build_sample_audio_assets.py --validate-only
python3 tools/build_sample_audio_assets.py
python3 tools/audio_source_audit.py
```

The full build reads the pinned instrument repositories listed in
`tools/build_opening_audio.py` from `SOURCE_ROOT/opening/piano` and
`SOURCE_ROOT/opening/cello`, or from `--opening-source-root`.

The canonical builder never generates a source waveform. The four former
generators are retired compatibility gates and cannot write release assets.
`BGMPlayer` and `AudioManager` report a missing asset as an error and leave that
cue silent; they never synthesize a substitute.

Expected audit result:

```text
AUDIO_SOURCE_AUDIT_OK assets=172 bgm=32 ambience=51 sfx=89 source_libraries=28 recordings_or_samples=172 procedural=0
```

The builder normalizes every Ogg page to a filename-derived stream serial and
recomputed checksum. Two consecutive complete builds must therefore produce
identical hashes for all 172 masters rather than changing RC provenance through
random container metadata.

The audit also rejects known semantic substitutions such as metro halls behind
goshiwon walls, food courts in convenience stores or casinos, thermometer
beeps as barcode scanners or queue calls, truck passes as buses, and radio controls as roulette
wheels. This proves provenance, inventory, hashes, basic duration/loudness,
semantic source identity, and absence of known synthesis code. It does not
approve musical taste, fatigue, or final mix quality. Those remain human
listening gates.

### Story cue placement

| Cue | Player action or scene | Entry and exit |
|---|---|---|
| Casino floor | Enter the Jeongseon floor | Bowed bass and syncopated piano share the table track’s four chords and 16-bar loop at 92 BPM. |
| First kiss | Daeun or Jiyeon's first kiss and its follow-up | Both share the 6/8 cello and piano phrase. An authored silence still closes the cue. |
| Notebook | Opening notebook, bedside recollection | The opening runs into the notebook coda. The four-bar bedside reprise ends in room tone. |
| Cold, reveal, loss | First authored dramatic accent of a run month | Each meaning uses its own recording. The spent month follows the save. Gallery replay uses a local debounce. |

The casino and first-kiss performances use the pinned VSCO cello and Salamander Yamaha takes listed per output in the manifest. Rebuild both from the same source checkouts with `tools/build_opening_audio.py --branch-scores --sources <directory>`.

## Hands-on effects, 2026-12-02

The keypad now plays a single mechanical keystroke. Its 200 ms file includes the
release and silence after it. The phone version uses the same master through the
existing telephone filter. The old 1.15 s typing recording contained several
strokes for each press. The scanner edit retains 260 ms of a recorded barcode
reader. Sending a text plays 210 ms of the recorded telephone tone. All four
preserve the original recording and license references in the manifest.

Tracing and the final decision use separate portions of the CC0 ballpoint writing
take. The 227 ms tracing stroke supports repeated input. The 369 ms final stroke
has an 82 ms release. Focus uses a brief paper movement and confirm uses the pen
onset. Source takes, timings, filters, fades, gains, source hashes and output
hashes are in the eight file entries in AUDIO_SOURCE_MANIFEST.json. For edits
that reuse a previous release master, the inputs are under assets/audio at
main revision 2d345a45b35d87282b75a058a8a529bf9072f260. The recorded ballpoint and page-turn masters remain available
in the current source tree.

Two 280-frame Godot captures exercised the same keypad, writing, scan and phone
widgets at 30 fps with the original and revised effects. Each yielded 448,000
stereo PCM frames. Source, full-run audio and game audio contract checks passed.

The remaining physical cues used by these widgets retain their recordings.
`paper_handle` accompanies sliding the wrapped item, using the recorded paper
rattle. `ink_close` uses a shorter release from the same paper source on
backspace. `queue_chime` is the recorded public-address chime on transfer
completion. `phone_vibrate` uses the OwlishMedia recording of a vibrating phone
on the surrounding story page. These four have separate timing or source
material from the single-press, send and decision cues.

## Year two, Jiyeon at the foot of the stairs and the noodle shop

BigSoundBank / Joseph SARDIN, [Steps (slipper on tiling) [0179]](https://bigsoundbank.com/steps-slipper-on-tiling-s0179.html), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Keep the original English BWF at SOURCE_ROOT/bigsoundbank/0179.wav. The three edits use different takes from the same tile-floor recording. Two steps try the fit, three turn in place, four approach before the door opens. No cue plays when the repaired pair returns. Source and cut positions are in the audio manifest.
