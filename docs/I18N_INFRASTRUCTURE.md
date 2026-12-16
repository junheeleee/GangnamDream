# Multilingual Infrastructure

Updated: 2026-12-12

## Status

Current first-launch policy is owned by the user-approved
[2026-10-15 launch decision](DECISIONS.md#2026-10-15-본편-출시-완료-조건과-목표일--사용자-승인).
KO/EN/JA/zh-CN/zh-TW remain the five intended launch languages. Native-language
review OPENs below are preserved historical observations, not additional first-launch
blockers. The required AI-assisted translation notice is distinct from those reviews;
its [copy owner](STEAM_PAGE.md#ai-보조-번역-고지) supplies the store draft and the
in-game language-selection notice. Disclosure is not a claim of native review,
completed localization, or legal certification. The retail game and year-one demo both offer the five built-in languages on first launch and in Settings. Community packs can add further languages.
The earlier status and wave-gate requirements below remain dated evidence under this
new launch-policy boundary. Actual Steam publication remains separately authorized.

The user's 2026-09-07 instruction authorizes full-game Japanese, Simplified
Chinese, and Traditional Chinese translation now; waiting for a final full-game
GO is no longer a prerequisite to authoring translation drafts. It does not
approve shipping claims or change the retail language allowlist. Each bounded
batch binds the Korean source revision and leaf hashes, is independently written
from Korean for each locale, preserves reviewed public-demo rows, and separates
draft generation, validated target acceptance, and native/rendered review.
Changed Korean leaves invalidate their cached targets instead of inheriting an
old translation's approval. Missing or stale translations remain visible debt.

The source-bound acceptance ledger travels with the repository. A matching
Korean leaf hash and target hash prove which text was checked; merely finding
an existing translation does not prove freshness. Worktree-private exchange
files are resumable drafts, not the sole permanent record. An unresolved
runtime consumer or missing overlay-validation contract blocks acceptance.
Chapter 5 inline read slots must retain their exact indices and order, and
alternatives within one reader row must remain distinct as required by the
runtime. Machine acceptance never closes the native or rendered-review gate.

Use `tools/full_game_localization.py inventory` to report the current source
and acceptance debt; `export --locale <code> --group <group> --ids <exact-roots>`
creates a bounded source-bound batch. After Korean-source comparison, `check`
validates its response and `import --accept` records the selected text. Export
before editing and retain that source record; if the target was edited manually,
take a new export for its current target hash before checking the final response.
Do not use the old Japanese pipeline's all/events writer as an incremental merge:
that writer can replace locale files instead of preserving the current overlays.
Read any existing overlay before adding rows and append only the owned IDs;
an Add File patch is not a safe append operation for a file that already exists.
Preview `audit_select.py --lane full-game-localization-overlays --list`, then run
that named lane; generic path selection with audit_scope edits can select unrelated
legacy/runtime checks even when the translation batch changes no runtime.

For new Japanese and Chinese UI keys, `tools/ui_translation_append.py` connects accepted
additions to the existing historical audits without a new per-batch compatibility
module. Keep the original import receipt's `batch` header in the ledger batch's
`official_receipt_headers_by_locale`, retain its receipt digest, and commit the
UI additions and matching ledger additions together. Its four-file snapshot includes
all three locale dictionaries and the ledger, even when a batch targets fewer locales.
Validation binds current
Korean leaves, targets, actual Git source manifests and append history; removing
the additions must restore the historical bytes exactly. Existing-key edits,
deletions, protected-demo rows and other group or source-manifest changes are outside this
append boundary. Run its focused self-test when changing the verifier, not for
every unchanged translation batch; independent text review and changed-screen
checks remain necessary. Native and release gates stay separate.

An existing-target correction needs its own declared scope and fresh official
export/check/import with `--replace-existing`, bound to the previous target hash.
Preserve the original batch and receipt; record the correction separately and do
not count it as new translation coverage. A reviewed exact Git correction proof
does not authorize arbitrary edits through the append-only path. Check changed
text in its actual label width before freezing the accepted append whenever possible.

The full scope includes every event text variant and Chapter 5 reader, every
ending variant, catalog text, and both static and dynamic UI. Packaged,
shipping-eligible, and dormant-authoring denominators are reported separately;
none is a runtime exposure or native-quality claim. The remaining work map is
[`queue_backlog/FULL_GAME_LOCALIZATION.md`](queue_backlog/FULL_GAME_LOCALIZATION.md).

Historical ORDER-126 scope (prior to the shared five-language selector): retail and the legacy V2 demo exposed only Korean and English through
`LocaleManager.SHIPPING_LANGUAGES`. ORDER-126 adds one deliberately narrow
exception: the staged M01-M06 story-demo namespace
`GangnamDream_StoryDemo_v1` exposes Korean, English, Japanese, Simplified
Chinese, and Traditional Chinese in its own first-run selector and StoryMode
language menu. It does not change the retail allowlist or Steam metadata.

| Code | Retail/V2 surface | Current story-demo surface | Story-demo font |
|---|---|---|---|
| `ko` | Shipping source | Source | Pretendard |
| `en` | Shipping strict fallback | Source fallback | Pretendard |
| `ja` | Prepared beta, hidden | 14/14 events · 100/100 leaves · 121/121 UI · 1/1 catalog | Noto Sans JP |
| `zh-CN` | Prepared, hidden | 14/14 events · 100/100 leaves · 121/121 UI · 1/1 catalog | Noto Sans SC |
| `zh-TW` | Prepared, hidden | 14/14 events · 100/100 leaves · 121/121 UI · 1/1 catalog | Noto Sans TC |

The three target overlays are direct Korean-to-target translations. The two
Chinese bodies are independently authored rather than OpenCC-converted copies.
Their native-language release gates remain OPEN: the exact candidate may be
played in all five languages after package L1/L2, but Japanese and Chinese
Steam language claims remain blocked until their respective native reviewers
approve voice, meaning, and rendered context.

`LocaleManager.SHIPPING_LANGUAGES` remains the retail player-facing allowlist.
Adding a language to `SUPPORTED_LANGUAGES`, or exposing it only inside the exact
story-demo custom namespace, is not permission to add it to retail first-run or
Steam metadata.

## UI Contract

The first-run language gate, title settings, and StoryMode language settings use
the same Korean/English notice pair with the existing legacy lookup. Japanese,
Simplified Chinese, and Traditional Chinese each receive one independently authored
dictionary value. These labels are read-only, wrap inside their parent, and never
become focus destinations or change the language allowlist, input handlers, or saves.
Source/translation acceptance and automated layout checks do not supply actual
screen or human observations; those limits remain explicit in the work record.

Unparameterized call sites continue to use `LocaleManager.ui(korean, english)`
or `_tr(korean, english)`. For a prepared language, the Korean source string is
used as the legacy lookup key in `locale/ui_<code>.json`:

```json
{
  "다음 주로": "translated value"
}
```

An absent key returns the English argument and records one unique miss in
`LocaleManager.get_ui_misses(code)`. It must never return Korean for a
non-Korean language. The source text is a content identifier for this layer, so
changing Korean UI copy after translation freeze requires moving the matching
dictionary key in the same commit.

Only the current 27 Korean keys whose call sites have genuinely different meanings use
the additional `LocaleManager.ui_context(context_id, korean, english)` API. The
29 reached context IDs remain flat top-level string keys in the same
`ui_<code>.json`; they are not gameplay IDs and do not introduce a second file
format. Korean and English return their supplied arguments byte-for-byte. A
prepared language resolves in this exact order:

1. community-pack context ID;
2. community-pack legacy Korean key;
3. built-in context ID;
4. built-in legacy Korean key;
5. the supplied English string.

Built-in and community dictionaries therefore remain separate caches. Merging
them before lookup would let a built-in context row incorrectly defeat an old
community pack's Korean-key override. When both context and legacy rows are
missing, the runtime records one deduplicated miss as `context:<id>` and returns
English. Refreshing community packs clears both provenance caches and all UI
misses. Existing community packs need no migration; a new pack may add context
IDs beside its existing Korean keys.

The ORDER-96 baseline source audit found 107 Korean keys whose then-current call
sites carried more than one English value. Thirty-four were formatting-only, 45
could share one target translation after an explicit semantic allowlist, and 28
required 30 stable context IDs across 37 call sites. At that revision the
historical inventory was `3,217 legacy + 37 context` calls and 2,730 legacy
Korean keys. The dated ORDER-96 audit evidence owns that exact historical
partition. The active manifest owns only the currently reached context rows,
including each surviving ID, Korean source, allowed English variants, owner
function, and call count; it does not rewrite the historical snapshot.

Before changing collector code, check its whole-file self-seal and invoke the real collector (helper-only tests can miss that guard); preserve historical pins through an exact successor proof rather than replacing them.

ORDER-97 adds a separate parameterized-template contract without reopening the
historical context meanings. Its migration revision measured `3,310 calls = 3,273 legacy +
37 context` and 2,780 unique legacy Korean keys. Later W1 and controller surfaces
and the later removal of three superseded context call sites changed the reached
inventory without changing the surviving meanings. The current measured inventory
is exactly `3,326 calls = 3,292 legacy + 34 context`, with 2,822 unique legacy
Korean keys and 29 reached context IDs. Japanese owns all
`2,822 legacy + 29 context = 2,851` rows; both Chinese regions currently hold
`legacy 85/2,822 + context 0/29`, plus their separate 37/37 narrow story-demo
UI overlay.

`LocaleManager.ui_format(ko_template, en_template, ko_args, en_args)` performs a
stable legacy-template lookup before inserting values. Korean and English each
validate and format their own template and argument list independently; their
arity may legitimately differ. A prepared-language hit must have the same
placeholder conversion kinds and order and the same newline count as the Korean
template, then formats with the target/Korean argument list. A miss formats the
English template with the explicit English argument list. Width and zero-padding
such as `%d` versus `%02d` may differ without changing the conversion kind.
Explicit positive-sign and precision modifiers are semantic and must match the
Korean template. An invalid percent sequence, wrong argument count or type,
reordered conversion, semantic-modifier drift, or newline drift fails closed
instead of returning a partially formatted or wrong-language string.

Nested values follow the same provenance boundary. Target arguments may contain
localized copy or locale-formatted money, while fallback arguments must be
produced explicitly in English; reusing a current-locale completed value on both
sides can produce an English parent with Japanese or Chinese content. The
collector locks exactly 15 raw-migration argument-provenance rows in addition to
the templates.

The current registry is `56 raw candidates = 48 migrated
lookup-before-format calls / 42 templates + 4 dynamic pair readers + 2
branch-selected literals + 2 locale money formatters`. Two pre-existing calls
were outside that raw-56 set because their template lookup order was already
correct: the Aruba status parent and GameState's year-choice quote. ORDER-97
separately split their target and English argument provenance. Runtime therefore
contains exactly 50 `ui_format` calls: the 48 raw migrations plus those two
supplemental existing calls. Registry validation rejects missing, extra,
duplicate, stale, or selector-partial path/function/template/signature/count rows
rather than adjusting the expected inventory.

The two exact whole-won owners remain
`CommitmentTask::_format_money` and `SeoulCycleBoard::_format_money`. They share
`LocaleManager.format_whole_won()` and are not template keys: the formatter keeps
whole-won digits, sign, and comma placement exact. `CommitmentTask` preserves its
signed English `KRW` prefix policy, while `SeoulCycleBoard` preserves its `won`
suffix; Japanese, Simplified Chinese, and Traditional Chinese emit `ウォン`,
`韩元`, and `韓元`. English fallback arguments that need the general
large-number formatter use an explicit English producer, never the active-locale
formatter.

The full-story month-cash panel has two supplemental whole-won consumers,
`MainGame::_full_story_cash_signed` and `MainGame::_show_full_story_month_cash`.
They are outside the historical raw-56/two-owner census. Validation binds one
signed `int(amount)` call and one opening/closing `int(snap[key])` call to their
actual producers; missing, duplicate, moved, or lossy calls fail closed. A source
without this entire feature remains a supported legacy case, not a partial-use
exemption. The real UI collector and its mutation tests enforce this boundary.

Every locale UI file is also a raw JSON source contract. Object keys must be
unique in the file itself; accepting the last value returned by `json.load` does
not make a duplicate key valid. Generation and audit tooling must reject raw
duplicates before using effective dictionary counts. Japanese and Chinese body
work must build on this locked inventory rather than reopening either key
migration.

The narrow story demo does not claim the full retail UI denominator. Its
`story_demo_localization_audit.py` collector locks 38 unique controller keys,
82 unique StoryMode keys, their merged set, and the localized default name as
exactly 121 required UI keys. A story-demo translation can pass this narrow
surface while the same locale remains incomplete and hidden in retail.

### Third-party notice chrome

The live title/settings notice reader uses `LocaleManager.ui` for the 14
Korean/English UI pairs in `content/meta/third_party_notices.json`: three surface
items, eight metadata/status labels and three section titles. The shared
`tools/third_party_notice_ui.py` provider validates those exact roles against
the actual reader. The two existing literal fallbacks retain their static source
identities; the other 12 are `ui_notice_chrome`, with the same provider used by
full-game collection and both regional audits. Missing or malformed roles,
duplicates, unexpected static overlap and unverified extra keys are errors.
The ZH audit's existing partial static-source views own no notice additions
unless both notice fallbacks are present. Reader validation still runs, and such
a partial view grants no notice extra-key exemption. Full collection and JA
require both fallbacks; complete ZH source inventories validate all 12 additions.

This scope is only navigation and explanatory UI. Asset names, provider and
copyright values, URLs, filenames, provenance ledgers and full legal/license
texts are not translation sources admitted by this provider. Localizing an
existing distribution statement does not certify its legal accuracy or package
compliance. Rendered layout and native-language approval remain separate.

### Full-game Holdem tutorial

The two Holdem rule slides use four raw Korean lookup keys: a title and body
per slide. `tools/holdem_tutorial_ui.py` reads the literal positional arguments
and verifies the existing lookup and display consumers. Full-game inventory and
the Japanese/Chinese UI audits share that provider; they do not add these slides
to the legacy demo's 701-key denominator. The raw body is translated before the
existing surface cleanup replaces the hint icon, so acceptance binds the raw
BBCode/newlines while rendered checks compare the cleaned text separately.
Unknown keys and malformed or overlapping sources are errors, not permission
to enlarge an extra-key allowlist. This source contract supplies neither native
quality approval nor a new shipping-language claim.

### Full-game ending aftermath cards

The consumed Chapter 5 sacrifice/outbound receipts select eight whole raw Korean
title-and-body keys from three `EndingSystem.gd` choice maps. The existing
`full_game_localization.ending_coda_ui_leaves` provider reads those literals and
checks the finite resolver → people-page → `_tr` → legacy dictionary lookup
statement shapes. It ignores comments/formatting, not changed guards, dispatch,
arguments or early returns. Duplicate/malformed roles, missing consumers and
overlap with existing/protected UI sources fail closed. Old signature-flag
cards and other unverified candidates are not admitted by this provider.

The full-game inventory and JA/ZH audits share the same source provider. These
keys remain outside the static retail/demo denominators; absent targets stay
missing in full-game inventory (and ZH strict mode), while present targets use
the existing UI/translation validators. Partial static test inventories without
the actual aftermath headings gain no extra-key allowance. Neither source
registration nor a translation receipt supplies rendered/native approval or
changes a shipping-language claim.

### General part-time shift cards

The full-game UI inventory and both regional audits use
`aruba_general_ui_leaves` for `SCENARIOS_GENERAL` in `scenes/ArubaGame.gd`.
It reads each scene, choice text and result tip with its English fallback.
These Korean keys go through `_loc` and `LocaleManager.ui`. The collector
checks the card readers and rejects duplicate keys, invalid pairs and
overlap with static or protected sources. Unknown strings remain errors.
Missing translations stay pending in the full-game inventory and fail
strict Chinese coverage. This provider leaves the demo inventory unchanged.
The dedicated store and delivery games use `CUSTOMER_TYPES` and
`DEL_ORDERS_DATA` under their existing demo contract.

## Content Contract

Localized content is an ID overlay, never a second gameplay database.

1. Load Korean gameplay data.
2. For every non-Korean locale, merge the complete English overlay.
3. For `ja`, `zh-CN`, or `zh-TW`, merge that locale's text overlay last.
4. A missing target row therefore shows English, never Korean.

Event overlays may contain only `id`, text variants, `description_if_known`,
`description_if_moral`, and choice text/result text. Choice order and count must
match Korean. Ending overlays must preserve every `description_if_known` key.
Gameplay conditions, effects, flags, backgrounds, portraits, CG ownership, and
routing remain in Korean source data.

Ending `condition` is an unrendered author note, not player copy or an evaluated
routing expression. It sometimes names hidden route scores. Do not translate it
into a newly exposed hint or count it toward translated dialogue/endings. New
prepared-language ending rows need title, body, and every conditional prose
variant, not this note. The first pilot's already-stored notes remain byte-bound
as historical metadata outside active translation receipts. A future UI consumer
must be separately designed and reviewed; keeping a note is not permission to
display hidden conditions. The historical collector included 34 such notes in
268 ending leaves; the player-text translation inventory contains 234 leaves.

Catalog text uses `locale/catalog_<code>.json` with these sections:
`assets`, `jobs`, `items`, `achievements`, `clues`, `thoughts`, and `news`.
Each section is an object keyed by the source row ID. Empty sections inherit the
English catalog.

## Public M01-M06 Story Demo Scope

The public story-demo translation unit follows only text reachable from
`StoryChoiceM1M6Playtest` and `StoryMode`; it does not inherit the retired
monthly action board's denominator.

- 14 Korean event variants, 29 visible choices, and 100 translatable leaves
  cover both M01 branches, both M04 entries and merge, M03-M05 character scenes,
  the two M06 risk roots, five common M06 choices, and the consequence ledger.
- The controller owns 38 unique UI keys and StoryMode owns 82. After overlaps and
  the default player name, each target locale must provide exactly 121 UI values.
- Only `jobs.job_01.name` is a required catalog row. This slice has no ending
  overlay.
- Korean and English remain the source/fallback pair. Japanese, `zh-CN`, and
  `zh-TW` each own a 14-row `story_demo_events.json`, the 121 required UI rows,
  and that one catalog name.
- The localized surface contains StoryMode choices plus scene-local actions;
  `주력/함께/여력`, AP cards, and weekly/monthly planning copy are not part of
  this product or its translation denominator.
- The staged custom user-data name is the only authority to expose all five
  language choices. Retail, V2, and ORDER-124 continue to follow their existing
  language surfaces and saves.

`story_demo_localization_audit.py` checks structure, token/newline parity,
Hangul and English-fallback leakage, region script, won meaning, canonical
names, every authored choice, and required UI/catalog rows.
`StoryDemoFourLanguageCheck.tscn` then drives one complete M01~M06 route per
locale; the five-run sweep covers both M01 variants and both M04 variants in
aggregate, plus M06, save/resume, and zero AP surface. Those checks make a
playable candidate; they do not judge native prose quality.

## Legacy 24-Week V2 Demo Scope

This older, larger denominator remains the retail/V2 migration and eventual
full 24-week translation baseline. It is not the ORDER-126 public story-demo
scope. `tools/demo_localization_scope.py` follows every
legal Week 1-24 bundle, foreground root, immediate follow-up, the complete
prologue closure, and the required Chapter 1 card. The current locked scope is:

ORDER-93 adds a fresh-start Month-One presentation without deleting the old
translation surface. Its four promise cards, primary/secondary labels, `0/2`
counter, one Start-Month action, three ownership tutorial pages, read-only record,
and four possible inline Week-Four primary traces are demo dynamic sources in
Korean and English and future source rows for Japanese, Simplified Chinese, and
Traditional Chinese. The old Month-One week/routine/review strings remain in
scope because committed/in-progress saves must still render them. Hiding a
control on the fresh path is not permission to delete its localization key.

ORDER-94 adds the fresh Seoul Cycle's month-specific board labels without
deleting those legacy surfaces. Its Month-One compatibility nodes plus Months
Two through Six contribute 28 dynamic pair occurrences and 24 unique Korean
keys. Every locale must distinguish the visible job, livelihood, people, and
recovery actions while preserving their deadlines and without translating
gameplay IDs or clock values into an overlay.

The final Seoul Cycle save-retry gate adds ten static UI pair-call occurrences
but only nine unique source keys because its retry button reuses an existing key.
Nine Japanese rows were added to keep the hidden UI beta complete. The final
manual-save failure gate then adds two more static calls sharing one new source
key and one Japanese row. These are static UI sources and do not change the
locked 730 dynamic occurrences / 701 unique dynamic keys below.

Every locale must preserve the ownership boundary in meaning, not merely token
shape:

- the four visible cards are promises Minjun can choose, and their order means
  primary/secondary rather than good/bad or success/failure;
- the tutorial may say that the world can interrupt, but it may not name Hyunsu,
  the unknown caller, or the Week-Four crisis before they arrive;
- `hyunsu_first_meet` is never translated as Minjun's appointment, self-note, or
  missed offer;
- each Week-Four bridge describes only the concrete trace of the actually
  completed primary promise and adds no moral judgment, forecast, stat, amount,
  or extra interaction;
- a missing-primary or legacy path uses the old scene text without inventing a
  generic trace.

The implementation-derived counts below include the new keys and all four trace
branches. The source manifest must lock these exact values; a count drop caused
by deleting legacy Month-One strings is a scope error rather than a documentation
adjustment.

- 72 visible events: 11 prologue, one Chapter 1 card, and 60 Week 1-24 events.
- 467 translatable event text leaves and zero endings. The Week-24 CTA is not a
  `finish_run` ending.
- 701 unique Korean lookup keys across 730 dynamic KO/EN pair occurrences,
  including the monthly planner, mandatory three-slide first-planner tutorial,
  opening cinematic, runtime event/name surfaces, portrait labels, the
  inventory-task contract, and every legal randomized
  convenience, delivery, resume, and interview surface. The randomized activity
  portion is 147 occurrences / 146 unique keys; the inventory task adds 32
  contract-pair occurrences. ORDER-93 adds exactly eight occurrences/keys:
  four player-facing Month-One decision verbs and four possible primary traces;
  ORDER-94 adds the 28 occurrences / 24 unique Seoul Cycle board labels above.
- Four asset names visible in the Week-21 market route.
- The 467 event leaves, 701 unique dynamic keys, and four asset names form 1,172
  unique demo translation sources in total. Repeated dynamic occurrences do not
  increase that source total.

`callback_escaped_dirty_trace` is a claimed receipt/source event whose visible
Week-24 foreground is `v2_dirty_trace_initial_call`; counting both would invent
a scene the player never reads. The scope manifest locks the source hashes and
the complete event-ID hash so a content change cannot silently leave the
translation plan stale.

The table below is the locked pre-ORDER-126 coverage snapshot for the legacy
24-week V2 denominator. It remains deliberately incomplete and does not count
the 121-key/14-event story-demo overlays above. Static UI is a separate claim
surface for any future 24-week or retail language claim: that broader product
cannot ship with its 2,816 required UI keys falling back to English even after
its event body is complete.

| Locale | Static UI | Events | Event text leaves | Dynamic keys | Demo catalog |
|---|---:|---:|---:|---:|---:|
| `ja` | legacy 2,816/2,816; context 29/29 | 1/72 | 8/467 | 9/701 | 0/4 |
| `zh-CN` | legacy 0/2,816; context 0/29 | 0/72 | 0/467 | 0/701 | 0/4 |
| `zh-TW` | legacy 0/2,816; context 0/29 | 0/72 | 0/467 | 0/701 | 0/4 |

Skeleton mode verifies this scope, existing rows, fallback paths, and the hidden
shipping state without pretending missing prose is complete. Per-language
`--strict` additionally requires 72/72 events, 467/467 leaves, 701/701 dynamic
keys, 4/4 catalog names, and zero direct English bypasses. It is expected to fail
until an approved body-translation wave is finished. Japanese has the required
terminology and source-shape validator now. `zh_translation_audit.py --strict`
adds 2,822/2,822 legacy UI keys and 29/29 context IDs, separate
Simplified/Traditional script and
terminology, Korean-won semantics, romanized-name locks, and a project-owned
regional font route. It cannot certify one region from the other region's text.
The narrow manifest-locked dynamic lookup routes currently report zero direct
English bypasses. A broader production-runtime scan separately reports 13
legacy `is_english()` branches and an AUTO reading-rate route that omits both
Chinese locales; Chinese strict mode intentionally fails on those blockers.

## Money And Units

The fiction and balance use Korean won in every language. Relabeling the same
numeric value with `¥` would turn 100 million won into 100 million yen or yuan
without conversion and materially misrepresent the story. The locale layer
therefore preserves the currency while localizing large-number reading:

| Locale | Example for 123,450,000 won |
|---|---|
| `ko` | `1.2억원` |
| `en` | `123.5 million won` |
| `ja` | `1.2億ウォン` |
| `zh-CN` | `1.2亿韩元` |
| `zh-TW` | `1.2億韓元` |

`GameState.format_money_compact()` exists for space-constrained surfaces. A
future total conversion may add an explicit exchange/value profile, but a
language switch alone never changes economic value.

Housing labels, loan products, job catalogs, default names, and legacy KO/EN
branches use the same rule: Korean for `ko`; target dictionary where present;
otherwise English.

## Font Gate

The project bundles `NotoSansJP-Variable.ttf`. When `ja` is active, `FontKit`
uses it as the primary font for the entire Japanese run—hiragana, katakana,
kanji, and Japanese punctuation—at exact `wght` values `400`, `600`, and `700`.
Weight-matched Pretendard follows for non-Japanese glyphs, and the bundled emoji
font is last. For `ko` and `en`, Pretendard remains primary and weight-matched
Noto Sans JP remains the next fallback. Locale changes mutate the shared role
resources in place so controls created before the change switch with the rest of
the UI.

This ordering is a correctness boundary, not an aesthetic preference.
Pretendard contains kana but does not contain the full Japanese kanji set, while
the bundled variable Noto source defaults to `wght=100`. Leaving Pretendard as
the Japanese primary therefore mixed Pretendard kana with Noto kanji and could
render the latter at Thin. `FontRoutingCheck.tscn` rejects that split by proving
the variable axis, the three exact weights, one Noto RID for representative
Japanese text, weight-matched KO/EN fallback, emoji-last ordering, runtime locale
switching, and zero direct product font loads. The font and its retained
`OFL-NotoSansJP.txt` came from the official Google Fonts Noto Sans JP
distribution.

SHA-256 locks:

- `NotoSansJP-Variable.ttf`: `c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f`
- `OFL-NotoSansJP.txt`: `babcfe66c8a098b2fa279bc724a3a342f8124f77ce18941fbcc1bbb39823cded`

ORDER-126 adopts the official Google Fonts variable TTFs
`NotoSansSC-Variable.ttf` and `NotoSansTC-Variable.ttf`. Simplified Chinese uses
SC as its primary; Traditional Chinese uses TC. Each active Chinese role uses
the exact variable weights `400`, `600`, and `700`, followed by weight-matched
Pretendard, Noto Sans JP, and the bundled emoji font. The regional primary
therefore wins before the JP shared-Han fallback, and an OS font is never the
primary evidence.

SHA-256 locks:

- `NotoSansSC-Variable.ttf`: `a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da`
- `NotoSansTC-Variable.ttf`: `864727d210d54f2537bbe23b3a839436c3992af72de9322af5270897246bd44f`
- `OFL-NotoSansSC.txt`: `1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9`
- `OFL-NotoSansTC.txt`: `1c05c68c34f9708415aada51f17e1b0092d2cea709bf4a94cd38114f9e73d7d9`

The adopted Noto Sans CJK JP/SC/TC family is distributed under SIL Open Font
License 1.1. The font files, retained license copies, full hashes, generated
notice data, and package copies are one release contract:

- <https://github.com/notofonts/noto-cjk>
- <https://github.com/googlefonts/noto-cjk/blob/main/Sans/LICENSE>
- <https://github.com/notofonts/noto-cjk/releases>

`FontRoutingCheck.tscn` requires the JA/SC/TC primaries, all three weights,
Pretendard and JP fallback ordering, emoji-last, and runtime locale switching.
This closes the deterministic font asset/routing gate for the macOS story-demo
candidate. It does not close translated-surface visual review on other target
platforms or any native-language release gate.

## Validation

```bash
python3 tools/i18n_coverage_check.py
python3 tools/multilingual_surface_audit.py
python3 tools/ja_translation_audit.py --scope ui
python3 tools/ja_translation_pipeline.py --scope demo --inventory
python3 tools/ja_translation_pipeline.py --self-test
python3 tools/ja_translation_audit.py --scope demo
python3 tools/demo_localization_scope.py --self-test
python3 tools/demo_localization_scope.py --lang all
python3 tools/zh_translation_audit.py --lang all
python3 tools/zh_translation_audit.py --self-test
python3 tools/story_demo_localization_audit.py --self-test
python3 tools/story_demo_localization_audit.py
godot --headless res://tools/I18nInfrastructureCheck.tscn
STORY_DEMO_ALLOW_ISOLATED_QA=1 \
STORY_DEMO_QA_BOOTSTRAP_NAME=GangnamDream_StoryDemo_RuntimeQA_docs \
  godot --headless res://tools/StoryDemoFourLanguageCheck.tscn
godot --headless res://tools/ModLayerCheck.tscn
godot --rendering-driver opengl3 --resolution 1280x800 \
  res://tools/ScreenshotQA.tscn -- --qa=i18n-layout --lang=ja
```

The story-demo runtime pass must end with
`STORY_DEMO_FOUR_LANGUAGE_CHECK_OK locales=5 routes=5 months=30 weeks=120 settlements=30 ap_surface=0 save=5 story=10 build=2026.08.31.1`.
The 30 months and 120 weeks are the five locale runs combined; one player run
is still M01-M06, 24 weeks, and six settlements.

The default full-game coverage command keeps English strict and prepared locales
in skeleton mode. Its current strict collector scans all 1,812 packaged event
descriptions and 35 endings: 1,707 shipping events plus 105 author-only events.
That pass contains the 1,707-event shipping release claim but is not the same
denominator. `ja_translation_audit.py --scope ui` requires all 2,822 legacy
UI keys and all 29 reached context IDs. It also
requires exact placeholder/newline parity, zero Hangul or yen conversion,
canonical names and casino terms, and no lock/unlock polarity reversal. The
dated ORDER-96 ledger preserves the historical `34 + 45 + 28` partition; the two
current source collectors lock only the reached `29 + 44 + 27` partition and
29-ID/34-call registry. The
runtime check proves alias normalization, five-layer context lookup,
provenance-preserving community refresh, UI miss logging, English
event/ending/catalog fallback, locale money labels, and bundled glyph coverage.
The parameterized registry additionally locks the raw `56 = 48 + 4 + 2 + 2`
disposition, the two supplemental existing calls, 50 runtime `ui_format` calls,
the two exact-money owners, 15 argument-provenance rows, and raw duplicate-key
rejection.

`ja_translation_pipeline.py` defaults to UI-only generation. Its read-only
`--scope demo --inventory` proves that the future wave contains exactly 467 event
leaves, 701 dynamic keys, four catalog names, and no ending: 1,172 unique demo
translation sources in total. Demo generation exits
with `BODY_TRANSLATION_HELD` unless `--allow-body` is passed after the approved
24-week source text is declared final; it merges those rows without deleting
existing static UI or out-of-demo translations. Every full-body scope requires
the separate `--allow-full-body` gate and does not accept that demo-text freeze.
The event-bearing `events` and `all` scopes collect the complete 1,812-event
packaged corpus (1,707 shipping + 105 author-only); `endings` and `catalog`
collect only their own full targets.
The source-hash cache lives under `.git` so generated drafts do not become release
assets.

`zh_translation_audit.py` reads both regions from the Korean source independently.
Its normal mode reports the still-incomplete legacy denominator without
claiming completion; the SC/TC font routes are now present, while the separate
story-demo audit owns the narrow translated slice. Its region-specific strict
mode requires 2,822/2,822 legacy
UI keys and 29/29 context IDs, the exact 72/467/701/4 demo body (1,172 unique demo translation sources),
zero direct English bypasses, every
context-unambiguous wrong-region character in the pinned OpenCC 1.3.1 classifier
set (4,093 for `zh-CN`, 3,804 for `zh-TW`), project-locked regional terms,
Korean-won meaning, approved romanized names, and a deterministic project-owned
SC or TC font. The dictionary data is classification-only: the audit never
converts or rewrites either translation. Identity/overlap entries such as
context-dependent `后`, `干`, `台`, `里`, and `系` are deliberately excluded from
the character ban; phrase rules cover locked usages and the same-revision native
review must judge every remaining context. Both regions reject CJK compatibility
ideographs and Han variation-selector sequences instead of silently normalizing
them, so a visually similar noncanonical encoding cannot bypass the classifier.
The remaining legacy/full strict failures are therefore release evidence, not
CI debt to hide; they do not contradict the separate narrow story-demo audit.
See
[`I18N_GLOSSARY_ZH.md`](I18N_GLOSSARY_ZH.md).
Numeric validation normalizes Korean-won values, signs, dates, times, durations,
counts, ordinals, ticket identifiers, native-Korean counters, and corresponding
Chinese numerals. Calendar months, month durations, ordinal units, and the demo's
sheet/building/vehicle/cup/line/pair classifiers remain distinct; colloquial
`월 220`, `즉시 200`, and `보증금 천에 월 오십오` are normalized as implicit
ten-thousand-won amounts. The check is source-driven so normal Latin/Chinese
spacing, natural singular classifiers, and idioms such as `一点` are not mistaken
for invented names or gameplay quantities. Same-revision native review remains
the semantic and context-dependent script backstop. The pinned classifier carries
its source revision, input hashes, derivation rule, and Apache-2.0 copy under
[`tools/data`](../tools/data/opencc_script_variants_1_3_1.json).

## Legacy 24-Week Translation Wave Gate

The 72-event/1,172-source Japanese wave for the older 24-week V2 denominator
remains held. The current M01-M06 body is already authored as a separate
14-event/100-leaf/121-UI candidate and must not be used to claim that
the legacy wave or full game is complete. The Japanese retail UI dictionary
remains a hidden beta and is not a shipping-language promise.
ORDER-97's L3 screen review is also still open: the user must select three actual
Batch A surfaces and three actual Batch B surfaces from the same candidate, and
one failure rejects the corresponding whole 23- or 24-call batch. Inventory,
template, or screenshot automation does not supply that evidence.
Once the approved 24-week source text is declared final, the remaining wave requires:

1. A terminology and character-address sheet before bulk translation.
2. Strict parity for all 72 demo events, choices, variants, dynamic strings, and
   the four visible catalog names; no demo ending is fabricated.
3. Zero Korean in target values.
4. Bundled deterministic fonts and 1280x800 layout captures.
5. A Japanese native reviewer directly comparing the Korean source and the same
   `demo_rc` at normal speed, plus replay of all legally reachable events and
   choices. Character voice, relationship distance, subtext, KRW weight,
   translationese, and causal meaning are human gates rather than key counts.

The current story-demo candidate, introduced by ORDER-126 and extended by
ORDER-140, the legacy 24-week Japanese claim, and the
eventual full-game Japanese release claim are separate. Passing the narrow
candidate does not satisfy the legacy denominator or 1,707-event/35-ending
full-game coverage. Passing its structure/font gates must never add `ja` to
retail `SHIPPING_LANGUAGES` or Steam metadata. Native review remains OPEN and
blocks the Japanese shipping claim, while the exact five-language candidate may
still be played for evaluation after package L1/L2.

## Chinese Regional Wave Gate

The current M01-M06 Chinese story-demo wave was introduced by ORDER-126 and
extended by ORDER-140. `zh-CN` and `zh-TW` now own separate
14-event/100-leaf/121-UI/1-catalog translations made directly
from Korean; OpenCC or another script conversion did not create the second
region. The larger legacy 24-week body remains held. Official character Hanja
must not be invented, so established romanized names remain locked until a
user/native decision updates the glossary and validator together.

For the narrow story demo, each region must pass the exact localization audit,
its dedicated SC/TC font route, all legal M01 and M04 branch shapes, M06,
save/resume, and rendered package checks. That makes the locale selectable in
the isolated candidate, not in retail.

Before either legacy 24-week Chinese claim, that region requires:

1. 2,822/2,822 legacy UI keys, 29/29 context IDs, and strict parity for all 72 demo events, 467 event
   leaves, 701 dynamic keys, and four catalog names: 1,172 unique demo translation
   sources in total; no ending is fabricated.
2. Zero Hangul, kana, untranslated English prose, direct English bypass, wrong-
   region script, currency conversion, or placeholder/paragraph drift.
3. Korean won preserved as `韩元` with `万/亿` for `zh-CN`, and `韓元` with
   `萬/億` for `zh-TW`.
4. A project-owned SC or TC font that wins before JP shared-Han fallback and has
   complete license, hash, package notice, and target-platform evidence.
5. A Mainland Chinese native reviewer for `zh-CN` and a Taiwan native reviewer
   for `zh-TW`, each directly comparing Korean against the same `demo_rc` at
   normal speed and replaying every legal event and choice.

Those reviewers judge voice, relationship distance, subtext, aftertaste, Korean
cultural explanation, KRW weight, causal meaning, regional glyph forms, and real
layout. Each OPEN gate blocks its regional Steam/shipping claim, but it does not
block local play of the exact ORDER-126 candidate after package L1/L2. A narrow
demo approval never authorizes the legacy 24-week denominator, the
1,707-event/35-ending full-game Chinese release, or a retail addition to
`SHIPPING_LANGUAGES` or Steam metadata.
