# Story Consistency System

Updated: 2026-12-14

## Purpose

`content/meta/story_rules.json` is the language-independent source for story facts that must not drift between Korean text, English overlays, routing code, portraits, and backgrounds.

The ledger does not replace the save-compatible flag system in one risky rewrite. It first makes hidden assumptions measurable, then moves runtime routing to typed facts in controlled slices.

## Event ID Is the Join Key

Every authored event keeps one stable ID across all layers:

- Korean source and localized text overlays
- executable prerequisites and outcomes
- participants and their role in the physical scene
- background, portrait, CG, ambience, and transition contracts
- route simulation and regression tests

Do not infer these facts from prose or filenames. A rewrite may keep the event ID
for save compatibility while changing its title, venue, or wording; the contracts
attached to that ID must change in the same commit.

### Executable prerequisites

`logic.prerequisites` is the first generic runtime-owned gate. It accepts `all`
and `any` groups whose clauses use a dotted state path:

```json
{
  "logic": {
    "prerequisites": {
      "all": [
        {"path": "turn", "op": "gte", "value": 20},
        {"path": "player.job.id", "op": "in", "value": ["job_03", "job_08"]},
        {"path": "flags.scene_seen", "op": "neq", "value": true}
      ]
    }
  }
}
```

Supported operators are `eq`, `neq`, `in`, `not_in`, `gte`, `lte`, `truthy`,
and `falsy`. Runtime context currently exposes `turn`, `player`, and `flags`.
New domains must be added to one context builder rather than read ad hoc inside
each scheduler branch.

### Participant roles and audiovisual expectations

An in-person scene may add `participant_roles` and exact expectations:

```json
{
  "presentation": {
    "channel": "in_person",
    "scene_location": "convenience_store",
    "participants": ["player", "daeun"],
    "participant_roles": {"player": "customer", "daeun": "clerk"},
    "expected_background": "convenience_night",
    "expected_portrait": "daeun_smile",
    "expected_ambience": "convenience"
  }
}
```

`story_consistency_audit.py` joins this declaration to the event JSON, visual
contract, and scene-audio manifest. A customer scanning the register, a company
manager visiting an unemployed save, or a Korean restaurant showing a cafe must
fail before playtest.

### Speaker-owned knowledge and register

New 1–24 week authored dialogue and message events declare `speech.speakers` in
their event rule. Knowledge belongs to the person who says it; a shared
`speech.references` bucket is forbidden because it cannot prove which character
knows the fact.

```json
{
  "speech": {
    "speakers": {
      "daeun": {
        "register_basis": "Daeun keeps polite speech with Minjun in the demo.",
        "references": [
          {
            "fact": "Daeun remembers Minjun's name",
            "source": {
              "kind": "prior_choice",
              "event_id": "arc_daeun_01_meet",
              "choice_index": 0
            }
          }
        ]
      }
    }
  }
}
```

Allowed sources are the speaker's own fact, a public fact, something physically
observed in the current scene, a prior event, or one exact prior choice. Prior
event and choice sources must exist and cannot occur only after the speaking
event. Every speaker also states a non-empty `register_basis`; this points to the
character/relationship voice rule and is not a generic honorific table.

If a person speaks only inside one choice result, that speaker declares the exact
zero-based `choice_indices`. This keeps the base scene's location and channel
honest while still proving a phone answer or reply that exists only after one
decision. A remote event that contains more than one actual sender lists every
speaker in `presentation.participants`; `remote_actor` remains the primary sender
that owns the surface and portrait contract.

Scheduler facts may keep stable week numbers, but character-facing dialogue,
messages, admission slips, and scene prose use the calendar language people in
the world would use. A fact such as `exam_week24_saturday_0900` can therefore own
the route while the visible slip says `June 27, 9:00 a.m.` Numeric labels such as
`Week 24` belong to the planner and debug surfaces, not authored story prose.

The first ratchet covers all 32 events in `core_loop_v2_events.json`: 27 with
authored speech or message payload require this contract, while five solo action
bridges are explicitly exempt with written reasons. It does not force the other
1,565 events into a guessed backfill. Any new event in this V2 file must be
classified before the audit passes.

## Contract Layers

### Typed facts

An enum fact gives one concept one legal state at a time. Current first-pass facts are:

- `father.life`: alive -> concern -> hospitalized -> passed
- `relationship.jiyeon.phase`: unmet -> acquainted -> dating -> married, then a verdict state
- `sangchul.truth_resolution`: hidden -> known -> one final resolution

`requires`, `forbids`, `produces`, and per-choice `choice_produces` may only use declared values. A rule cannot require and forbid the same fact.

### Legacy bridge

`logic.legacy` records the current boolean implementation while migration is in progress:

- `requires_flags`: facts the scheduler must already know
- `forbids_flags`: states that make the event impossible
- `produces_all`: flags every choice must set
- `produces_any`: flags at least one choice must set

The audit compares producer contracts with the actual event choices. This catches a newly added choice that forgets to close an arc.

### Exclusive outcomes

`exclusive_flag_groups` describes flags that cannot be produced together by one choice. The first groups cover romance route ownership, Jiyeon's verdict, and Sangchul's truth resolution.

### Scene presence

Every high-risk remote scene declares:

- `channel`: `in_person`, `internal`, `phone`, `video_call`, `message`, `memory`, or `narration`
- `scene_location`: where Minjun and the camera physically are
- `remote_location`: where the off-screen participant is
- `remote_actor`: who is on the other end
- `portrait_role`: `present`, `remote`, `local`, or `none`
- `expected_portrait`: the exact wardrobe/expression asset required by the location contract

For remote media, identical local and remote locations are invalid. A remote portrait must resolve to the declared remote actor. `internal` is reserved for one physically present participant thinking or investigating alone; it requires one local portrait and cannot declare a remote actor or location.

### Dynamic scene locations

`current_housing` and `current_workplace` are state-owned scene locations, not
generic fallbacks. When an event uses one of these keys, the event background,
story-rule presentation, visual contract, audio profile, and transition contract
must all retain the same dynamic key. Runtime resolves it from the current save
only when the scene opens.

Do not replace `current_housing` with `goshiwon_room` merely because Minjun starts
the game there. Likewise, an office scene that requires `current_workplace` must
also carry an executable employment prerequisite. A remembered specialization or
past company flag cannot make an office scene valid after Minjun quits.

For a present-day scene authored with the old `late_night` background, check
`ImageRegistry.is_current_home_night` before using the gosiwon illustration.
Only the listed at-home scenes follow the story housing resolver and the
corresponding room tone. Keep the original night art for the gosiwon and
place-specific memories. An authored CG or paragraph location takes priority.

### Exposed-event state coverage

`content/meta/exposed_event_state_contracts.json` owns the state review for
events the current runtime can actually expose. `event_director_audit.py`
calculates the same roots used by foreground, bridge, and arc scheduling, then
closes over direct and deferred follow-ups. The contract stores SHA-256 hashes
for both the root ID set and the exposed closure, so a different set with the
same count cannot silently replace it.

Every exposed event is exactly one of:

- `state_sensitive`: declares the relevant `employment`, `housing`,
  `relationship`, `father_life`, and `location` assumptions.
- `reviewed_neutral`: carries a written reason why state-like prose does not
  constrain the live save.

Newly exposed events fail the audit until reviewed. High-risk scenes additionally
require matching story, visual, and audio contracts. This is a reachability
ratchet, not a claim that dormant events or human-only visual continuity are
already correct.

### Scene transitions

Demo-critical follow-up edges declare one of four modes:

- `same_location`: camera and physical location must remain identical.
- `explicit_move`: the destination description must name the move or arrival.
- `time_cut`: the destination must carry an authored Korean and English time cue.
- `memory_cut`: the destination must identify the recalled time and place in both languages.

Every contract owns `from_location` and `to_location`. Non-local cuts also own exact `arrival_cue_ko` and `arrival_cue_en` strings that must occur in the destination event. The audit follows the real `follow_up_event` edge, resolves presentation locations before background fallbacks, and rejects undeclared demo jumps.

## Scene Presupposition Ledger (2026-12-10)

`content/meta/scene_presuppositions.json` records what each scene's prose takes
for granted: who Minjun has met, what a speaker was told, what happened, who is
alive, the relationship stage, money, possessions, housing, job, body and the
calendar. Each check quotes a short Korean phrase from the event and states the
live-state clause that must hold when that phrase is shown. The runtime never
reads this file.

- Static (CI, `tools/audit.sh`): `python3 tools/scene_presupposition_audit.py`.
  Every quote must still exist in the Korean event text. Rewriting a quoted line
  fails until the entry is reviewed with the edit.
- Runs: `GODOT=... python3 tools/run_consistency_probe.py OUT` plays the policy
  profiles through W48 with `tools/ConsistencyProbe.tscn`, then
  `python3 tools/scene_presupposition_audit.py --runs OUT` checks every quote at
  the moment it was shown, plus automatic rules that need no entry: a scene
  repeated in one run (events with `cooldown` are exempt), the father present in
  person after `father_passed`, season words against the month, and a paragraph
  opening with a month name that is not the current month.
- State paths: `week`, `month`, `money`, `assets`, `housing`, `job`, `health`,
  `mental`, `loans.*`, `holdings`, `inventory`, `cast.<who>.met|stage`, `flags`
  (`has`/`lacks`), `log` (last eight action-log lines), `seen` (events earlier in
  the run) and `chose` (`event:index`). Operators: `eq`, `neq`, `in`, `not_in`,
  `gte`, `lte`, `has`, `lacks`, `contains`, `not_contains`, `truthy`, `falsy`, and
  `any` groups.
- Off-screen routine (applying to other jobs, a gig through the warehouse
  foreman) may be implied. A named person's words, a first meeting, a
  relationship stage, a death, money spent and a past choice may not: those
  must come from a scene the run actually played.
- Coverage: year 1 is complete for the 113 scenes that 66 policy runs reached
  (120 checks); year 2 adds the 90 W49–W96 scenes that 54 runs reached
  (211 events / 176 checks); year 3 adds the 108 newly reached W97–W144
  scenes (323 events / 240 checks); year 4 adds 82 W145–W192 scenes
  (482 events / 289 checks in total, years 1–5, scope weeks 1–240).

## Runtime Visual Grammar

- `in_person`: full standing portrait over the physical location, no media badge.
- `internal`: one local reaction portrait over the physical location, with no invented second participant or media badge.
- `phone`: compact right-side inset, `VOICE CALL / 통화 중`, and a remote suffix in the name tag.
- `video_call`: the same spatial separation with a video-call label.
- `message`: media badge; a remote sender may use the inset, while a local reaction portrait stays full size.
- `memory`: compact inset at quieter opacity. It is not a person physically entering the room.
- `narration`: no portrait.

Use the zero-based choice index in `presentation.result_channels` when a reply changes who is present. A missing index inherits the scene. `in_person` brings the sender into the declared location. `narration` clears the inset, speaker and media badge. Apply the same rule on a direct result load and after a language change. The source rule stays immutable.

A delayed sender's name and badge appear with the portrait. An expression change keeps the speaker on screen. During a dissolve, retain the inset crop and multiply its captured opacity by the outgoing fade.

For a companion leaving during a choice result, set `result_portrait_exit_paragraph` on that choice. Use the zero-based source paragraph where the companion has already left. The standing portrait and nameplate disappear together, including after loading or changing language. Use `result_paragraph_backgrounds` for the same indices. A return to `current_housing` restores the saved home's lighting and ambience.

CGs remain authoritative. A split-screen phone CG may hide the standing portrait, but the channel badge still states the scene grammar.

### Dialogue staging

Use `dialogue_staging[event_id].body` and zero-based choice keys for results. Each entry in `lines` corresponds to one source paragraph across all five languages. Use a registered actor for one clear voice and an empty string for narration or mixed voices. Wrapped pages retain the source cue. `voices` permits named speakers outside the frame. Unscored local portraits keep their identification beside the portrait.

Use `guests` for up to two additional portrait IDs per paragraph in a physical meeting. Clear the seats on departure. Use `offstage` for an absent lead, `inserts` for detail cuts, `react_at` for delayed expression changes and `hang_up` for the first paragraph after a call. The scene channel and CG own physical presence. Seats and speaker focus never write to the save.

Use `readings` for route text, `variants` for alternate lengths and `preface` only when the fifth-year ledger prepends a receipt to an unchanged ending. Unknown lengths clear the attribution. Run `story_consistency_audit.py` and `StoryPresenceCheck.tscn` after edits.

For a fixed body or an explicitly checked reading, key `acting` by the original zero-based paragraph. A `turns` array spells out the speaker of each quoted segment and an empty string for each adjacent narrative segment. Verify the boundary pattern in all five scripts. The renderer uses punctuation only to locate reviewed cuts. Unrecognized text falls back to its source block. Page wrapping retains the same exchange index. Save, locale reflow and the dialogue log track the current reply, while choices, location changes and audio retain their original source indices.

Use `expression` only within a reviewed costume group. Use `frame` values `near`, `apart` or `close` sparingly, and `pause` for a skippable 180 ms breath at a source transition. Keep guests opaque. Reduced motion and held advance omit that breath and camera movement. Check M23 with and without the ticket memory in both conditions. Its short reading plus the memory has the same paragraph count as the normal reading without the memory.

## Current Baseline

The current pass separates runtime exposure coverage from deep authored-ledger
coverage instead of treating either percentage as proof of total correctness:

- Runtime roots: 404
- Exposed closure: 561 / 561 classified
- Exposed state-sensitive events: 552
- Exposed reviewed-neutral events: 9
- State dimensions: employment 113, housing 242, relationship 283,
  father life 173, location 516
- Full story + visual + audio contracts required: 26 high-risk events
- Ledger events: 321 / 1,841 (17.4%)
- Typed logic contracts: 132
- Remote/media presentation contracts: 121
- Dynamic location contracts: 147
- Authored transition contracts: 94 / 94
- Unauthorized demo location jumps: 0
- Unclassified non-player portraits with phone/message titles: 0
- Demo father-contact logic targets: 4 / 4

The migrated Father peaks are now explicit as well. The prologue call remains at the rainy bus stop reached by the previous scene; the result boards a bus, and only `Back at the goshiwon / 고시원에 돌아온 뒤` authorizes the notebook background change. Minjun later waits opposite an inpatient examination room on Father's third day in a Changwon hospital; Father appears in a hospital gown only after the door opens, and the return trip is to Seoul. Changwon-home meetings and calls use the worn home cardigan, while the late illness call changes acting without changing clothes. The 23-second artifact scene now establishes a Seoul-bound KTX eleven minutes after it passed Changwon Jungang Station; the old call uses a compact `MEMORY / 기억` inset with Father at his Changwon home, never a body standing inside the train. Its buildup cannot alter state, and only the terminal call/no-call choice applies the legacy effects. The final passing call begins in Minjun's actual current housing, then separates the winter Seoul KTX platform or Seoul deal room from the empty Changwon hospital room or next-morning hospital call. Neither buildup link can commit Father's death, money, mental, or moral state before the terminal scene.

Seasonal romance now uses the same movement grammar. Both sea routes remain physically inside their KTX through the root and either dialogue branch, then use an explicit arrival cue before the final East Sea or Haeundae decision owns the beach CG and state. Both fireworks routes remain at the same Hangang riverside before launch; their buildup has no particles, explosion cue, or state change, and the final decision alone owns the first visible and audible shell.

Daeun's first-night peak is a same-location contract across four events. `current_housing` resolves once from the live save and remains the physical room through both buildup routes and the final decision, whether Minjun currently rents a goshiwon, one-room, villa, or apartment. Daeun remains in the same navy convenience-store polo and beige cardigan; only her acting progresses from normal to sad to a restrained smile. The scene uses city light and indoor rain-on-glass audio, never rain particles inside the room. Buildup choices cannot alter state, and only the terminal choice owns the legacy relationship, affinity, mental, Moral Tint, and completion outcomes.

Sangchul's first meeting is likewise a same-location contract across its two opening routes and final answer. All four events remain in the early-spring Sinchon real-estate office with Sangchul physically present in the same clothes; only his expression moves from measured warmth to seriousness. The measure/coffee buildup cannot change stats, flags, cast stage, or artifact ownership. Only the three final answers may advance Sangchul, preserve the Changwon pause seed, and grant exactly one business card.

Sangchul's deduction is an `internal` same-location chain in Minjun's live housing. The paid-in-full certificate and archived-business routes contain no state changes and converge only after the case number, Mapo address, dates, and registered owner agree. The final 15-second choice alone may establish or defer the truth and grant `clue_father_broker`. `hidden_whole_picture` uses the same live-housing rule instead of inventing a return to the goshiwon.

Sangchul's casino invitation starts as a `message` in Minjun's live housing, moves through two `internal` calculation routes, and reaches the original local reply without changing location or room tone. Only the accepted reply issues a ticket and follows an `explicit_move` contract to the Jeongseon exterior, where Sangchul resets to `in_person`. The declined route cannot show the casino or imply that Sangchul entered Minjun's room.

Hyunsu's employment news is a `message` in Minjun's live housing with Hyunsu shown only as the remote accounting-route sender. The photo and failed-exam memory links remain in that same room and cannot mutate state. `hyunsu_comforted` selects the knocked-door memory; its absence selects the respectful-waiting memory. Both routes require an explicit Saturday move to the old-neighborhood restaurant before Hyunsu becomes `in_person`, the cafe/intimate audio bed begins, or the physical business card can enter inventory.

Exposed callbacks and career scenes now obey the same state contract. Calls,
messages, private memories, and domestic reflections follow Minjun's live housing
after every move; Sangchul's in-person tea confession stays in a cafe. Father's
medication message occurs on a public-transit trip home, so it remains valid for
unemployed, part-time, and salaried saves. Routine reflections use work, income,
and schedule language instead of inventing an office. Hold'em-to-negotiation and
career-specialization results require a current job at the moment they are
scheduled, including after a later resignation.

These are ratchets. `minimum_ledger_events` cannot fall, the exposed ID hashes
cannot drift without review, and the unclassified communication count cannot rise
above zero.

## Authoring Workflow

1. Write or identify the event in Korean source JSON.
2. Add its rule to `story_rules.json` before wiring visuals.
3. Declare typed prerequisites and outcomes for a critical arc.
4. Declare scene presence whenever dialogue is not physically co-located.
5. Add a transition contract when a demo-critical follow-up moves camera, place, time, or memory frame.
6. Run `python3 tools/story_consistency_audit.py`.
7. For presentation changes, run `StoryPresenceCheck.tscn` and `ScreenshotQA --qa=story-presence` in Korean and English.

Do not infer channels from localized prose at runtime. Text scanning is only an audit signal; authored data owns the result.

## Migration Order

1. Audit-only ledger and remote-presentation runtime: complete.
2. Demo weeks 1-24 prerequisite evaluation from the ledger: in progress.
3. Migrate job-dependent and romance-critical events with participant and A/V
   contracts.
4. Move repeated choice effects into one validated effect evaluator.
5. Resolve MORAL_TINT through authored presentation profiles rather than
   scattered color literals.
6. Remaining authored arcs, then ambient/random events.

Hard contradictions fail the build even if an aggregate quality score is high. Coverage percentage is progress, not permission to ship an impossible scene.
