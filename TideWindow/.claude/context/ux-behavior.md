# UX Behavior — TideWindow
> Slice of PROJECT_CONTEXT.md | Read when writing View code (feature-algorithm.md PRE-STEP), FW-13
> Source: PRD §5 — User Research & UX Psychology (personas, JTBD, emotional journey, cognitive load budget, behavioural patterns, mental models)

## Section 5 — USER RESEARCH & UX PSYCHOLOGY

> Phase 0 outputs — complete BEFORE any UI design decision. Every feature traces back here.

### 5.1 User Personas

> ⚠️ Persona = BEHAVIOR ARCHETYPE, NOT a demographic. Demographics placed LAST to avoid anchoring bias.

| PERSONA 1 | The Window Chaser |
|---|---|
| 🎯 Goals (Functional) | Pick the single best window in the next 72 hours across 4–9 known spots │ Avoid driving out on a window that turns out to be unfishable │ Stop re-deriving the same rule from memory every time |
| 😣 Pain Points | Cross-reading three sources takes 6–10 minutes and is done 3–5× weekly, usually after dark │ Personal spot rules live in a Notes file that is never actually cross-referenced, so a good window at a less-used spot gets skipped │ Tide tables give extremes only, so "the last two hours of the ebb" has to be interpolated in their head |
| 💡 Motivations & Emotions | Wants to feel: **confident**, **in-control**, **not second-guessing**. Explicitly does NOT want to feel entertained or rewarded |
| 📱 Tech Behavior | iPhone, one-handed, screen dimmed, often in a vehicle or on a dark shore. Already pays for at least one weather or marine app. Comfortable with numbers, hostile to fluff |
| 💬 Representative Quote | "I don't need it to tell me the tide. I need it to tell me whether tonight is the night, before I put the rods in the truck." |
| 📊 Demographics (supplementary) | Age: 25–60 │ Gender: skews male │ Occupation: mixed, often shift work │ Income: mid │ Location: US coastal and Great Lakes ← placed last, not used as anchor |

| PERSONA 2 | The Weekend Provisioner |
|---|---|
| 🎯 Goals (Functional) | Find the deepest minus tide in the next two weeks │ Confirm there is legal parking and a walkable access path near the flat │ Commit to a plan days ahead with other people depending on it |
| 😣 Pain Points | Annual tide booklet gives numbers but no wind and no access │ Arrives to find no parking, or the flat already covering │ Cannot plan more than a few days out without opening a desktop browser |
| 💡 Motivations & Emotions | Wants to feel: **prepared**, **capable**, **not scrambling** |
| 📱 Tech Behavior | iPhone, plans on the couch on a Wednesday evening. Screenshots things to share in a group chat |
| 💬 Representative Quote | "Tell me which Saturday, and tell me where I'm parking." |
| 📊 Demographics (supplementary) | Age: 30–65 │ Occupation: mixed │ Location: US Pacific Northwest, New England, Gulf ← placed last |

| PERSONA 3 | The Coastal Surveyor |
|---|---|
| 🎯 Goals (Functional) | Find when observed or predicted water level crosses a specific threshold at a specific station │ Schedule a crew against that crossing │ Cite the station and datum in a field record |
| 😣 Pain Points | Manual CO-OPS queries per station │ Interpolating between published extremes introduces error they cannot document │ No mobile tool exposes the datum alongside the number |
| 💡 Motivations & Emotions | Wants to feel: **trusted**, **in-control**, professionally defensible |
| 📱 Tech Behavior | iPhone in the field, iPad or desktop in the office. Will check the app against the official NOAA page at least once and abandon it if they disagree |
| 💬 Representative Quote | "If it can't tell me which datum it's using, I can't put it in a report." |
| 📊 Demographics (supplementary) | Age: 28–55 │ Occupation: survey, marine construction, shellfish management, academic field work ← placed last |

### 5.2 Jobs-to-be-Done Canvas

| Persona (Archetype) | Functional Job "When… I want… so I can…" | Emotional Job "so I feel…" + Design Implication |
|---|---|---|
| The Window Chaser | When I finish work and I'm weighing whether to drive out tonight, I want to see which of my spots is worth it and at exactly what time, so I can commit to one window instead of cross-reading three sources in the dark. | Emotion: **confident, not second-guessing** / Design: the home screen is a ranked verdict list, not a tide chart. The chart is the proof, one tap down. If the first paint requires the user to interpret anything, the design has failed. |
| The Weekend Provisioner | When a big minus tide is coming this weekend, I want to know which flat is exposed longest and where I can legally park, so I can plan a trip other people are relying on. | Emotion: **prepared, not scrambling** / Design: the horizon must extend past the forecast horizon with tide-only windows explicitly flagged, and access points (parking, ramps, paths) are first-class objects on the spot, not a map afterthought. |
| The Coastal Surveyor | When I need a specific water level at a specific station, I want to see the crossing time with the datum and the source stated, so I can put it in a field record. | Emotion: **trusted, professionally defensible** / Design: every numeral carries unit + datum + timestamp in the same accessibility element (AP-05). The station ID is visible, tappable, and links out to the NOAA station page. |

> **JTBD CONFLICT [JC-001]:** Persona 3's job requires exposing raw water-level series and datum machinery on the main surface; Persona 1's job requires the main surface to carry a verdict and nothing else. Resolution: the verdict list is the default surface for all personas, and the provenance layer (station, datum, model run, observed vs predicted) lives one tap down on Spot Detail, always present, never on the ranked list. Logged as RK-09 (Business) in Section 24.1 and as A/B hook `FeatureFlags.provenanceOnRow` in Section 21.3.

### 5.3 Emotional Journey Map

| Journey Phase | Target Emotion (specific) | UX Mechanism | Validation Signal |
|---|---|---|---|
| Discovery | skeptical → intrigued | App Store screenshot SS-01 shows a ranked verdict list with real station names, not a tide curve. The first three lines of the description name the three-source problem explicitly | App Store product page conversion rate > 4% |
| Onboarding Step 1 | curious, no pressure | Location permission is NOT requested. Step 1 asks only "where do you fish?" with a map search field; "Use my location" is an optional secondary button | Step 1 completion > 90% |
| Onboarding Step 2 | in-control | The nearest CO-OPS station is proposed with its distance and name; the user can accept or pick another from a list of the 5 nearest | Step 2 completion > 85% |
| Onboarding Step 3 | recognised | Three rule presets shown ("Last of the ebb", "Deep minus tide", "Dawn glass-off"), each stated in plain language with the exact thresholds visible. No account, no sign-in | Step 3 completion > 80% |
| First Value Moment (FVM) | accomplished, confident | The ranked list renders with a real scored window for the spot just created. Target: **< 90 seconds and ≤ 4 steps from first launch** | FVM completion > 70% within the first session |
| Regular Use (Habit Loop) | effortless, in-flow | Open → ranked list is already correct → decide. Target: **decision in < 10 seconds from cold launch**. Habit trigger is the user's own schedule, reinforced only by the Live Activity of a window they armed | D7 retention > 35%; median time-to-decision < 10s (measured app_opened → window_armed or app backgrounded) |
| Error Moment | helped, not blamed | Forecast unavailable never blanks the screen: the tide-only verdict is shown, capped at MARGINAL, with a `colorWarning` "Wind data unavailable — tide only" banner and a Retry. Copy never implies user error | Error recovery rate > 70% (retry tapped or session continues) |
| Churn Risk | re-invited, not guilted | The single churn trigger is a false GO — the user drove out and it was bad. Intervention: the post-window one-tap "How was it?" prompt fires in-app (never as a push) and a "worse than scored" answer opens the rule with the specific factor that scored highest highlighted, so the miss becomes a rule refinement instead of a broken promise. **No re-engagement push exists (AP-06)** | Rule-edit rate after a "worse than scored" response > 40% |

### 5.4 Cognitive Load Budget

| Screen | Decisions (N) | Primary Action (dominant) | Progressive Disclosure | Complexity |
|---|---|---|---|---|
| Windows (ranked list) | 1 | Tap the top window row — dominant because it is the only row whose score bar is filled in `colorAccent` at `.headline` Semibold, at the top of the list, with everything below it in `colorTextSecondary` at lighter weight | Rationale strings are one line truncated; full factor breakdown revealed on tap. Days beyond today revealed on scroll | SIMPLE |
| Spot Detail | 2 (arm this window / scrub to another) | "Arm Window" — full-width, `colorAccent` fill, pinned below the curve | Tier 1: curve + band + verdict + arm button. Tier 2 (on scroll): factor breakdown, access points. Tier 3 (on tap): station provenance sheet, raw prediction table | MODERATE |
| Add Spot | 3 (place pin / confirm station / choose preset) | "Next" — one decision per step, three steps, never all on one screen | Enforced by step separation: the station list and the preset list are separate steps, never co-visible | MODERATE (by construction) |
| Rule Editor | 5+ (stage, height band, gust ceiling, wind arc, cloud/light) | "Save" — but the live score-bar preview at the top is what the eye lands on | **Mandatory progressive disclosure plan:** the editor opens with Stage + Gust only (the two factors carrying 80% of score weight). "More conditions" reveals height band; a second tap reveals wind direction arc; a third reveals cloud and light. Order is fixed and matches the scoring weight order so the user tunes the highest-impact factor first | COMPLEX |
| Spots (map + list) | 2 (select spot / add) | "+" in the nav bar | Spot rows show name + station only; rules and access points on tap | SIMPLE |
| Settings | 3 (units, subscription, data sources) | None dominant — this is a settings screen and dominance would be wrong | Data source attribution and cache controls in a footer section | SIMPLE |
| Paywall | 1 (start trial) | "Start 7-day free trial" — `colorAccent` fill, the only accent element on screen | Feature comparison table is scroll-revealed below the fold; annual/monthly toggle above the CTA | SIMPLE |

### 5.5 Behavioral Design Patterns

> ⚠️ Only applied where genuinely serving user goals. Manipulative patterns = ABSOLUTELY FORBIDDEN. Three of the five standard patterns are deliberately NOT used here; the reason is stated rather than the row omitted.

| Pattern | Feature Applied | Implementation Mechanism + Concrete Example | Success Metric |
|---|---|---|---|
| Variable Reward | **NOT USED** | Deliberately excluded. A variable reward on a forecast tool trains the user to open the app for the feeling of checking rather than to make a decision, which directly opposes the North Star (windows acted on, not sessions). Any implementation would also require celebratory motion, forbidden by AP-04. | — |
| Progress Visibility | E01-F01 Add Spot | Three-step onboarding shows a 3-dot progress indicator at `.footnote`, no animation on advance beyond `AppMotion.screenEnter`. Progress is shown because the user needs to know the setup is short, not to create momentum. | Onboarding completion > 80% |
| Loss Aversion | **NOT USED** | Deliberately excluded. The obvious implementation ("this window closes in 2h!") manufactures urgency from a natural process and would degrade exactly the trust the product sells. The Live Activity countdown is factual, not framed as loss, and it only exists for a window the user explicitly armed. | — |
| Social Proof | **NOT USED** | Deliberately excluded. There is no social layer (Section 0.5.2 do-not-copy). A "12,000 anglers use TideWindow" line on the paywall would be the only instance and is not worth introducing a claim we would then need to keep true. | — |
| Commitment & Consistency | E04-F01 Rule Editor | The user writes their own rules in step 3 of onboarding (choosing a preset) and refines them after each window. Because the rules are the user's own encoded knowledge, the switching cost is knowledge they authored — not data we hold hostage. Rules are exportable as JSON from Settings, deliberately, so the commitment is voluntary. | Rule-edit rate within first 14 days > 45% |

### 5.6 Mental Model Alignment

| Interaction Pattern | User's Prior Mental Model | Our Implementation | Delta | Bridge Strategy |
|---|---|---|---|---|
| Reading a tide "time" | From tide tables: tides are four discrete events per day (two highs, two lows) | We present continuous *windows* (spans), derived by interpolating between extremes | **Significant** | Familiar metaphor + teaching moment: the Spot Detail curve always shows the two bracketing extremes labelled with their published times and heights, and the window band is drawn *between* them, so the user sees the derivation. Onboarding step 3 preset names use the user's own vocabulary ("Last of the ebb"), not ours ("stage fraction 0.6–1.0") |
| "Score" on a 0–100 scale | From other apps: a score is a rating of quality, often opaque | Our score is a weighted sum of four factors the user configured, fully decomposable | **Minor** | Tapping any score opens the factor breakdown showing each factor's contribution in points. No score is ever shown without that breakdown one tap away |
| Picking a spot on a map | From Maps: a pin is a place with an address | Our spot is a coordinate that is also *bound to a station* up to 40 km away | **Breaking** | Onboarding step 2 is dedicated entirely to this bridge: it shows the proposed station name, its distance, and one line of copy stating that tide predictions come from that station, not from the pin. The station chip remains visible on every screen showing that spot's numbers |
| Wind direction | From weather apps: an arrow, or "NW" | Rules use a *preferred bearing arc* (a direction plus a tolerance) | **Significant** | Gestural affordance: the rule editor's direction control is a compass dial the user drags to set both centre and arc width, with a live count of how many of the next 20 windows would pass. Never a numeric bearing text field |
| Arming a window | No prior model — closest is setting an alarm | Arming starts a Live Activity and optionally a notification | **Significant** | Onboarding does not teach this. The first time a GO verdict appears, the "Arm Window" button carries a one-time `.footnote` caption: "Puts a countdown on your Lock Screen." Dismissed permanently after the first arm |

