# iOS PRD ULTIMATE v6.4

## iOS PRODUCT REQUIREMENTS DOCUMENT

### [PRODUCT NAME / APP NAME]

Ultimate Template v6.4 · Senior PO Edition
Best-of v4.5 EN + v5.0 Senior PO · 27 Sections (0 → 26) · 14 Quality Gates · Production-Ready · AI-Executable · Zero-Ambiguity

| Field | Value |
|---|---|
| App Name | [AppName] (≤30 chars for App Store) |
| Bundle ID | com.[company].[appname] |
| Platform | iOS 17+ (primary) │ iOS 18+ (preferred) |
| Version | v1.0 — DRAFT |
| Created | [DD/MM/YYYY] |
| Updated | [DD/MM/YYYY] |
| Product Owner | [PO Name] |
| Status | 🟡 Draft │ 🔵 In Review │ 🟢 Approved │ 🔴 Deprecated |

*This document is an internal asset — Do not distribute until approved*

---

## Section 0 — DOCUMENT INDEX

> Read this section first. 0.3–0.5 are the blocks the build framework consumes.

### 0.1 Section Number Remapping

> **Superseded (v6.3 / framework v25.0).** This table used to bridge the old
> section numbers hardcoded across `init-prd.md`, `feature-algorithm.md`,
> `ux-hig-enforcement.md`, `architecture.md` and `onboard-existing.md` — 25 such
> integers still exist there and 7 of 9 were wrong. Nothing ever told Claude to
> read the table, so correctness depended on it being noticed while skimming.
> `scripts/prd-contract-check.sh` now resolves every required block by HEADING
> TEXT, which survives renumbering, and writes `.claude/context/.prd-section-map.md`;
> `/init-prd` STEP 1.5 runs it and STEP 3 onward reads the map, never the integers.
> If you are on a pre-v25 framework that has no such script, restore this table
> from git history — otherwise ignore it.

### 0.2 Content Locator Index

> Where each piece of information lives. Code-ready blocks are marked ▸.

| Content Item | Section |
|---|---|
| App Name, Bundle ID | 4 |
| Tech Stack | 8 |
| Color Palette | 0.3 |
| Data Models | 9.1 (conceptual) + 10 (@Model) |
| Domain Rules | 9.3 |
| Features + Acceptance Criteria | 11 |
| Motion & Emotion Contract | 14 |
| Components + Service Protocols | 13 |
| Security / Network / Privacy Manifest | 20.2 / 20.3 / 20.4 ▸ |
| Performance NFRs | 20.1 |
| UX Psychology, JTBD | 5.2 + 5.4 |
| Milestones, Roadmap | 23.1 + 23.3 |
| AppRoute enum | 12.1 ▸ |
| AppError taxonomy | 9.4 ▸ |
| KeychainKey enum | 10.2 ▸ |
| Analytics events | 21.1 ▸ |

### 0.3 Color Palette (for AppColors.swift)

> FILL THIS IN BEFORE IMPLEMENTATION STARTS. 6-character hex codes, NO #.
>
> **Contrast target: ≥ 5.0:1, not 4.5:1 (★ v6.4).** Both text tokens
> (`colorTextPrimary`, `colorTextSecondary`) against both surfaces
> (`colorBackground`, `colorSurface`), in **both** light and dark. `colorPrimary`
> and `colorAccent` against `colorBackground` need ≥ 3.0:1 (WCAG 1.4.11).
>
> WCAG AA's floor for body text is 4.5:1, and writing the floor here is what
> breaks builds: framework v26.3 measured Apple's runtime audit
> (`performAccessibilityAudit(for: .contrast)`) rejecting a 4.54:1 pair with
> "Contrast nearly passed". On framework v26.4+ a palette at the floor is
> flagged straight away — `scripts/contrast-check.sh` treats 4.5-5.0 as a warn
> band, and `bash scripts/ci-checks.sh --strict --section contrast` fails on it.
> On v26.3 it cleared the paper check silently and only failed at Phase 6, once
> the app existed. The margin makes both checks agree either way.
>
> `colorTextSecondary` must be a real hex. "Use the system secondary label
> colour" is not an answer — `.secondaryLabel` on `.systemBackground` fails the
> same audit.
>
> Tools: Xcode Accessibility Inspector · `bash scripts/ci-checks.sh --section contrast`.

| Token Name | Light Mode (hex) | Dark Mode (hex) | Usage |
|---|---|---|---|
| colorPrimary | [e.g. 1B4F8A] | [e.g. 5C9FE8] | Primary action, buttons, links, NavigationBar tint |
| colorSecondary | [e.g. 1565C0] | [e.g. 4A8FD4] | Secondary action, chip backgrounds, highlights |
| colorBackground | [e.g. FFFFFF] | [e.g. 1C1C1E] | Screen background (.systemBackground) |
| colorSurface | [e.g. F5F5F5] | [e.g. 2C2C2E] | Card / grouped content / sheet background |
| colorAccent | [e.g. E53935] | [e.g. FF6B6B] | Accent / destructive / badge / notification dot |
| colorSuccess | [e.g. 2E7D32] | [e.g. 66BB6A] | Success states, confirmation banners |
| colorWarning | [e.g. F57F17] | [e.g. FFB74D] | Warning toasts, pending / in-review states |
| colorTextPrimary | [e.g. 212121] | [e.g. F5F5F5] | Body text, headlines (.label) |
| colorTextSecondary | [e.g. 757575] | [e.g. 8E8E93] | Subtitles, captions, placeholders (.secondaryLabel) |
| colorBorder | [e.g. E0E0E0] | [e.g. 38383A] | Dividers, separators, input field borders |
| colorSkeleton | [e.g. EEEEEE] | [e.g. 3A3A3C] | SkeletonView shimmer base color (RedactedModifier) |
| colorOverlay | [e.g. 000000, opacity 0.4] | [e.g. 000000, opacity 0.6] | Modal overlay / scrim (use Color opacity modifier) |

> Once filled in, this section is the single source of truth for generating AppColors.swift. Dark Mode pairs are mandatory per HIG. Each token = 1 Color Set in Assets.xcassets/Colors/.

### 0.4 Project Configuration

> Fill this in at project start.

| Config Item | Value (fill in the [ ]) |
|---|---|
| PRD Template Version | iOS PRD Ultimate v6.4 |
| Swift Version Target | [Swift 6.2] <-- replace with actual version |
| Minimum iOS Deployment | [iOS 17.0 / 18.0] <-- taken from Section 4 App Overview |
| Architecture | [MVVM (default) / TCA / Clean Arch] |
| Total Quality Gates | 14 gates total (G-01 to G-14, all defined in this document; G-14 audits Section 0.5) |
| MCP Servers Active | [Figma / GitHub / Notion / Linear / Supabase / Slack / Filesystem] |

### 0.5 Premium Aesthetic Direction (Phase 2M — MANDATORY, never omitted) ★ NEW v6.3

> **Gate G-14 is audited against THIS section.** Until v6.3 Phase 2M ran as
> internal reasoning and was never written down: its designated landing zones were
> Section 0.3 (exists — 12 hex tokens), Section 4 ("includes Visual Identity
> Direction" per the MASTER-PROMPT — **the row did not exist**) and Section 15.3
> (weight/tracking/symbol-weight rows — **also did not exist**). So the only thing
> that survived from a full aesthetic analysis was a colour table, G-14 had no
> artifact to audit, and the downstream build framework had to re-derive the whole
> thesis from scratch. This section is the fix.
>
> Every row must be a CONCRETE spec — a named token, a hex, a weight, a pt value.
> "Modern", "clean", "beautiful", "sleek", "premium", "intuitive", "seamless" and
> "elegant" are FORBIDDEN as the whole of any answer. If a row could be copy-pasted
> unchanged into a different app's PRD, it is not a decision — rewrite it.

#### 0.5.1 Emotional register & direction

| Field | Value |
|---|---|
| App category | [from Section 4] |
| Emotional register | [energetic-motivating / calm-trustworthy / bold-confident / warm-approachable / clinical-precise / editorial-elegant / playful-vibrant] |
| Why this register | [1-2 sentences tied DIRECTLY to the Emotional Job in Section 5 — not an arbitrary pick] |
| Visual identity direction (choose exactly ONE) | [Minimal-luxury / Bold-energetic / Warm-editorial / Clinical-precision / Playful-tactile / Dark-premium / ...] |
| Why this direction fits the persona | [1-2 concrete sentences] |
| The ONE signature moment | [the single screen or interaction this app will be remembered for. Exactly one. Four signature moments is zero signature moments] |

#### 0.5.2 Benchmarks — including what we deliberately will NOT copy

| App | What to learn from it (specific device, not "it's nice") | Currently verified |
|---|---|---|
| [AppName] | [e.g. "single-tint discipline: one accent hue, status carried by weight and position"] | [date checked] |
| [AppName] | [specific device borrowed] | [date checked] |
| [AppName] — **DO NOT COPY** | [the distinguishing element we are deliberately avoiding, so we don't look identical] | [date checked] |
| Rejected approach for this category | [one named approach common in this category + why it's wrong HERE] | — |

#### 0.5.3 Colour mood — the rationale Section 0.3's hexes must trace back to

| Field | Value |
|---|---|
| Primary hue family + reasoning | [colour-psychology reasoning tied to the Emotional Job] |
| Accent strategy | [which action it marks; contrast relationship to Primary] |
| Neutral temperature | [warm-neutral / cool-neutral / true-neutral] + why |
| Dark Mode strategy | [true-black OLED (battery + immersive) **or** elevated-dark (surface tiers carry hierarchy)] + why |
| Single-accent constraint? | [Yes — one accent hue app-wide / No — and the rule for when the second appears] |

#### 0.5.4 Typography & iconography (feeds Section 15.3 — rows now exist there)

| Field | Value |
|---|---|
| Heading font + weight + tracking | [SF Pro Display · Bold · tight] + reasoning |
| Body font + weight | [SF Pro Text · Regular] + readability reasoning |
| Numeric / data-heavy screens | [SF Pro Rounded / monospaced digit / n-a] + reasoning |
| Type scale | [named Dynamic Type TextStyles ONLY — .largeTitle … .caption2. Fixed pt values are FORBIDDEN] |
| SF Symbols weight (ONE value app-wide) | [.light / .regular / .medium / .semibold] — exceptions only for active-vs-inactive state |
| Filled vs outline rule | [filled = active/selected, outline = inactive] |
| Custom icon set needed? | [Yes/No] — if Yes: line weight + corner radius rationale |

#### 0.5.5 Motion personality → the Section 14 tokens it DERIVES

| Field | Value |
|---|---|
| Motion personality | [snappy & confident (lower damping) / gentle & fluid (higher damping) / playful & bouncy (success springs visibly bounce)] |
| Consequence for AppSpring damping | [the actual dampingFraction range this implies — fill Section 14.1 FROM this, not the other way round] |
| Consequence for AppDuration | [which durations shift from the 0.1/0.2/0.3/0.45 defaults, and why] |
| Which preset carries the signature moment | [AppMotion.___] |

> ⚠️ Direction of derivation matters. Section 14's token VALUES must follow from
> this row. Before v6.3 Section 14 shipped with all six spring constants
> pre-filled (`response:0.4 / dampingFraction:0.86`, etc.), so G-14's check
> ("motion personality matches the AppSpring/AppDuration defined in Section 14")
> was a *consistency* check against constants the template had already fixed — it
> passed while every app produced by this generator shared one motion language. A
> meditation app and a trading terminal got the same 0.96 button scale, the same
> 0.04s stagger and the same confetti on milestone.

#### 0.5.6 Premium signal checklist — each needs a concrete spec, none may be blank

| # | Signal | Concrete spec |
|---|---|---|
| 1 | Depth & elevation | [which surface tier carries shadow/blur; which tiers are flat. Name the tiers] |
| 2 | Purposeful micro-interaction | [3-5 SPECIFIC moments — not "every tap". Name the screen and the trigger] |
| 3 | Empty / loading state designed for THIS app | [not a generic spinner or placeholder — what does it actually show] |
| 4 | Whitespace rhythm | [the spacing scale + the row-height and section-gap values this density implies] |
| 5 | Content-first chrome | [how nav/tab bars recede — specific modifiers or treatments] |

#### 0.5.7 Anti-patterns — what this app must NOT do (≥5, and not restatements of a HIG rule)

> These are the highest-value rows in the whole section, because they are the only
> ones that make a choice obviously WRONG. A direction with no prohibitions will not
> change a single line of generated code. Write these first if it helps.

| # | Prohibition | Why it's wrong for THIS app |
|---|---|---|
| 1 | [e.g. "no card has a border AND a shadow — pick one per tier"] | [reason] |
| 2 | [ ] | [ ] |
| 3 | [ ] | [ ] |
| 4 | [ ] | [ ] |
| 5 | [ ] | [ ] |

#### 0.5.8 HIG anchors (≥3, cited — not summarised)

| HIG page | The RULE taken from it (verbatim rule, not a summary) | Fetched |
|---|---|---|
| [developer.apple.com/design/human-interface-guidelines/...] | [the specific rule] | [date] |
| [ ] | [ ] | [ ] |
| [ ] | [ ] | [ ] |

> If the network was unavailable: mark these `[UNVERIFIED — no network]` and say so
> out loud. Never fabricate a citation.

#### 0.5.9 Handoff to the build framework

> The iOS Claude Code Framework reads this section at `/init-prd`, slices it
> to `.claude/context/design-direction-prd.md`, and `/design-direction` then
> **ratifies** it — re-verifying the HIG anchors and benchmark claims, adding the
> framework-specific pieces (the GATE 8 single-use-component exception list, the
> AppFonts/AppTheme consequence block) and logging any disagreement — instead of
> authoring a second, independent thesis from a cold research pass. Framework
> FW-GATE-18 (Aesthetic Verdict) then scores every rendered screen against it.
>
> Sections 0.5.7 (anti-patterns) and 0.5.1 (the one signature moment) are the two
> the framework leans on hardest: they are what a reviewer can fail a screen against.

## ⛩ QUALITY GATES OVERVIEW

> 14 Quality Gates MUST PASS before moving to the next Phase. Gate failure = stop & fix, do NOT skip. This is a contract between PO, Design, Dev, and QA.

| Gate | Name | Pass Condition | Phase |
|---|---|---|---|
| G-01 | Zero Ambiguity | Every NFR must have a number + specific device model + measurement tool. Forbidden: "fast", "smooth", "logical", "good" | Phase 0→1 |
| G-02 | Domain Rules Complete | Every Domain Rule has all 6 components: Trigger / Pre-cond / Behavior / Post-cond / Exception / Test ID | Phase 1→2 |
| G-03 | Motion Tokens Defined **+ derived** | Every AppMotion token referenced in Features has a definition in Section 14 first, **14.1 values are filled (not the reference baseline copied verbatim without a stated reason), and 14.5/14.6/14.7 contain zero `[Add ...]` placeholders** ★ v6.3 | Phase 1→2 |
| G-04 | Cross-Validation 100% | Every Domain Rule has ≥1 Data Model field + ≥1 Feature AC + ≥1 AppError case. Empty cell = fail | Phase 2→3 |
| G-05 | Risk Mitigations Concrete | Every risk has a concrete mitigation. "We'll handle it" or "We'll fix if needed" = FAIL | Phase 2→3 |
| G-06 | Security Contract Complete | Every PII field and network call has an entry in Section 20.2 and 20.3. Missing = FAIL | Phase 3→4 |
| G-07 | P0 Features — All 12 Edges | Every P0 feature has ACs for all 12 edge cases: EMPTY_STATE through RTL_LAYOUT | Phase 3→4 |
| G-08 | Component Catalog Stable | Every UI pattern used ≥2 times is in Section 13. New tokens NOT added mid-sprint | Phase 3→4 |
| G-09 | AppRoute Complete | Every screen has an AppRoute enum case. NO string-based NavigationLink in the codebase | Phase 4→5 |
| G-10 | Interaction Spec Complete | Every list, form, sheet has a spec in Section 16. Missing spec = FAIL | Phase 4→5 |
| G-11 | Native Integration Verified | Deep links, push notifications, Spotlight tested successfully on a physical device | Phase 5→6 |
| G-12 | Accessibility Audit Pass | VoiceOver order table correct per screen, 0 traps, "Disabled" is NOT a reduced motion fallback | Phase 6→7 |
| G-13 | Analytics Live | Every P0 event fires in the dashboard. Funnel visible. A/B hooks connected to FeatureFlags.swift | Phase 7→8 |
| G-14 | Premium Aesthetic Direction Locked | **Section 0.5 is written and complete** ★ v6.3 — exactly 1 visual direction + 1 signature moment; ≥3 benchmarks incl. 1 explicit do-not-copy; ≥5 anti-patterns (0.5.7) that aren't restatements of a HIG rule; ≥3 cited HIG anchors (0.5.8); all 5 premium signals specced; Section 0.3 hexes trace to 0.5.3; Section 14.1 values derive from 0.5.5. No vague terms without a measurable value. **Before v6.3 this gate audited internal reasoning that never entered the document, so it was unverifiable from the delivered PRD.** | Phase 2.5→3 |

## Section 1 — EXECUTIVE SUMMARY

> Purpose: A <5-minute overview for C-level & stakeholders. Write AFTER all other sections are complete.

| Field | Content |
|---|---|
| 1.1 Product Vision | [Format: "For [user] – who is [pain] – [AppName] is the [category] that helps [benefit]. Unlike [competitor], we [differentiator]."] |
| 1.2 Core Problem | [Specific, measurable problem. Cite market data — not qualitative] |
| 1.3 Business Opportunity | [Market size, business impact, reason to act now (urgency)] |
| 1.4 Proposed Solution | [High-level summary — do NOT go into technical detail here] |
| 1.5 North Star Metric | [The ONE metric reflecting core value. E.g.: "meaningful connections / week". NOT DAU] |
| 1.6 Key Success Metrics | [3–5 most important OKR/KPI: DAU, D7 retention, NPS, crash rate, revenue with specific targets] |
| 1.7 MVP Scope | [3–5 core features in V1. Tied to Phase 1 in Section 23] |
| 1.8 Timeline Overview | [Discovery → Design → Dev → QA → Beta → Launch + projected dates] |

## Section 2 — DOCUMENT INFORMATION

> Purpose: Clear version control, traceability, accountability. Every content change must have an entry.

### 2.1 Change Log

| Version | Date | Author | Description of Changes |
|---|---|---|---|
| v0.1 | [Date] | [Author] | Document initialized from template v6.4 |
| v0.2 | [Date] | [Author] | [Update content] |
| v1.0 | [Date] | [Author] | Official approval — All 14 Gates green |

### 2.2 Approval Matrix

| Role | Name | Dept | Date | Signature |
|---|---|---|---|---|
| Product Owner | | | | |
| Tech Lead / Architect | | | | |
| UX Lead / Designer | | | | |
| QA Lead | | | | |
| Business Stakeholder | | | | |
| Security / Privacy Lead | | | | |

## Section 3 — STAKEHOLDERS & TEAM

> R=Responsible A=Accountable C=Consulted I=Informed

### 3.1 RACI Matrix

| Activity | PO | Dev | Design | QA | Lead |
|---|---|---|---|---|---|
| Defining Requirements | A/R | C | C | I | I |
| JTBD & UX Research | C | I | A/R | I | I |
| Domain Model & Business Rules | C | A/R | I | C | C |
| UI/UX Design & Prototyping | A | C | R | I | I |
| Technical Architecture | I | A/R | I | C | A/R |
| Motion & Emotion Design | C | C | A/R | I | I |
| AppMotion.swift codegen | I | A/R | C | I | I |
| Feature Implementation | I | A/R | C | C | I |
| Security Review | I | A/R | I | I | A/R |
| Accessibility Audit | C | C | C | A/R | I |
| Quality Gates Review | A/R | C | C | C | C |
| App Store Submission | A/R | C | I | C | I |
| Go-to-Market | A/R | I | C | I | I |

### 3.2 Stakeholder Map

| Name / Organization | Role | Influence | Expectations & Concerns |
|---|---|---|---|
| [Name] | [Role] | 🔴 High | [Specific expectations] |
| [Name] | [Role] | 🟡 Medium | |
| [Add more] | | | |

## Section 4 — APP OVERVIEW

> Single source of truth for app identity. Every team member MUST read this section before starting any task.
>
> ★ v6.3 — the three Phase 2M rows at the bottom are new. MASTER-PROMPT v6.2 stated
> that this section "includes Visual Identity Direction — Phase 2M", and no such row
> existed: the prompt was updated to v6.2 while this template stayed at v6.1, so one
> of Phase 2M's three designated landing zones was simply absent. Full detail lives
> in Section 0.5; these are the at-a-glance rows, because this is the section
> everyone actually reads.

| Field | Value |
|---|---|
| App Name | [AppName] — ≤30 characters for App Store |
| Bundle ID | com.[company].[appname] |
| Platform | iOS 17+ (primary) │ iOS 18+ (preferred) |
| Min iOS Target | [iOS XX.X] — Reason: [coverage data from App Store Connect Analytics] |
| Target Users (Behavior Archetype) | [The Overwhelmed Planner / The Aspiring Creator] — do NOT use a demographic like "35-year-old woman" |
| Core Value Proposition | [One sentence: what problem is solved for whom, what is the measurable outcome] |
| North Star Metric | [User-outcome metric — e.g. "tasks completed per active week" — NOT DAU/MAU] |
| D1/D7/D30 Retention Targets | D1 > __% │ D7 > __% │ D30 > __% |
| Crash Rate Ceiling | < 0.1% of sessions (Apple Organizer 7-day rolling) |
| App Store Category (Primary) | [e.g. Productivity, Health & Fitness, Finance] |
| **Visual Identity Direction** (Phase 2M) ★ v6.3 | [the ONE direction chosen in Section 0.5.1 — e.g. "Minimal-luxury: single-tint discipline, status by weight not colour"] |
| **Emotional Register** (Phase 2M) ★ v6.3 | [from Section 0.5.1 — e.g. calm-trustworthy] |
| **The ONE Signature Moment** (Phase 2M) ★ v6.3 | [from Section 0.5.1 — the screen or interaction this app is remembered for] |
| Monetization Model | Free │ Freemium │ Paid ($__) │ Subscription ($__/month) │ IAP |
| Out of Scope (V1) | [Feature A] — Phase 2 │ [Feature B] — Not planned │ [Feature C] — Business decision |

## Section 5 — USER RESEARCH & UX PSYCHOLOGY

> Phase 0 outputs — MUST be complete BEFORE starting any UI design decision. Every feature must trace back here.

### 5.1 User Personas

> ⚠️ Persona = BEHAVIOR ARCHETYPE, NOT a demographic. "35-year-old woman" = FAIL. "The Overwhelmed Planner" = PASS. — v6.0 FIX: Demographics placed LAST to avoid anchoring bias.

> ▸ PERSONA 1 | Fill in one table per persona. Typically 2–4 personas is enough.

| PERSONA 1 | [Persona Name] — [Archetype: The Overwhelmed Planner] |
|---|---|
| 🎯 Goals (Functional) | Goal 1 │ Goal 2 │ Goal 3 — tied to the JTBD below |
| 😣 Pain Points | Frustration 1 │ Frustration 2 │ Frustration 3 — specific, measurable |
| 💡 Motivations & Emotions | Emotions they want to achieve: confident / in-control / not-judged / capable / safe / proud |
| 📱 Tech Behavior | Primary device, apps commonly used, time spent/day, comfort level |
| 💬 Representative Quote | ["A characteristic quote reflecting the mindset — written as a real person would say it"] |
| 📊 Demographics (supplementary) | Age: __ │ Gender: __ │ Occupation: __ │ Income: __ │ Location: __ ← Placed last, not used as anchor |

### 5.2 Jobs-to-be-Done Canvas ★

> ⚠️ Phase 0 output. Must be complete before any UI decision. JTBD Conflict → Q-xxx in Section 25.

| Persona (Archetype) | Functional Job "When… I want… so I can…" | Emotional Job "so I feel…" + Design Implication |
|---|---|---|
| [Archetype Name] | When [situation], I want to [action], so I can [outcome]. | Emotion: [confident / in-control / not-judged / capable / safe / proud] / Design: [The single most important UX choice this demands] |
| [Archetype 2] | [Add JTBD] | [Add more] |

### 5.3 Emotional Journey Map ★

> ⚠️ Define the TARGET emotion at each touchpoint — this is the compass for every UX/UI decision. Must NOT be left blank.

| Journey Phase | Target Emotion (specific) | UX Mechanism | Validation Signal |
|---|---|---|---|
| Discovery | intrigued, not overwhelmed | [specific feature/design choice] | App Store conversion rate > X% |
| Onboarding Step 1 | curious, no pressure | "Skip for now" visible. Progressive disclosure. | Onboarding completion > X% |
| First Value Moment (FVM) | accomplished, confident | [exact screen/action — target < N steps from install] | FVM completion > X% |
| Regular Use (Habit Loop) | effortless, in-flow | [habit trigger + friction eliminated] | D7 retention > X% |
| Error Moment | helped, not blamed | [error copy + recovery UX — spec Section 20] | Error recovery rate > X% |
| Churn Risk | re-invited, not guilted | [re-engagement trigger — spec Section 22] | Re-engagement > X% |

### 5.4 Cognitive Load Budget ★

> ⚠️ If a screen has > 3 decisions: a Progressive Disclosure plan is mandatory. The primary action MUST be visually dominant without needing to be read.

| Screen | Decisions (N) | Primary Action (dominant) | Progressive Disclosure | Complexity |
|---|---|---|---|---|
| [Screen Name] | [N] | [element + why dominant] | [what's hidden, what reveals it, order] | SIMPLE / MODERATE / COMPLEX |
| [Add screens] | | | | |

### 5.5 Behavioral Design Patterns ★

> ★ NEW v6.0 IMPROVEMENT: Concrete implementation examples added for each pattern.

> ⚠️ Only apply when genuinely serving user goals. Manipulative patterns that exploit users = ABSOLUTELY FORBIDDEN.

| Pattern | Feature Applied | Implementation Mechanism + Concrete Example | Success Metric |
|---|---|---|---|
| Variable Reward | [feature] | [Mechanism] — EXAMPLE: Daily streak reveal shows a random motivational badge from a pool of 20, so users are curious what they will get — not a fixed reward. | [engagement metric] |
| Progress Visibility | [feature] | [Mechanism] — EXAMPLE: Onboarding shows a 5-step pill progress bar. Completing step 2/5 triggers confetti_burst so user feels momentum, not fatigue. | [completion rate] |
| Loss Aversion | [feature] | [Mechanism] — EXAMPLE: Streak expiry uses "Your 7-day streak disappears tomorrow" not "Keep your streak". Shows count-down timer. Opt-in: user must choose to dismiss. | [retention metric] |
| Social Proof | [feature] | [Mechanism] — EXAMPLE: Below primary CTA: "12,847 people completed this today". Number updates live. Shown ONLY after user's first visit to reduce pressure on first impression. | [trust signal metric] |
| Commitment & Consistency | [feature] | [Mechanism] — EXAMPLE: Onboarding Step 1 asks user to choose their goal (no login required). This micro-commitment creates investment before asking for account creation at Step 3. | [conversion metric] |

### 5.6 Mental Model Alignment ★

> ⚠️ Delta = Significant or Breaking → Bridge Strategy is mandatory. Missing a bridge = users get confused and abandon.

| Interaction Pattern | User's Prior Mental Model | Our Implementation | Delta | Bridge Strategy |
|---|---|---|---|---|
| [e.g., Creating an item] | [How apps they know handle this] | [How we design it] | None / Minor / Significant / Breaking | [tooltip / onboarding step / metaphor / gesture affordance] |
| [Add] | [Add] | [Add] | [Add] | [Add] |

## Section 6 — MARKET & COMPETITIVE ANALYSIS

> Purpose: Place the product in market context. Define positioning, differentiators, sustainable competitive advantage.

### 6.1 Market Context

| Category | Content |
|---|---|
| TAM (Total Addressable Market) | [Figures + source: Statista, Grand View Research, etc.] |
| SAM (Serviceable Addressable Market) | [Realistically reachable segment] |
| SOM (Serviceable Obtainable Market) | [Realistic target in the first 18 months] |
| Market Trends (3–5) | [Trends with direct impact — tied to specific product decisions] |
| Regulatory / Legal | [GDPR / PDPA / App Store policies / industry-specific regulations] |

### 6.2 Competitive Landscape

| Competitor | Strengths | Weaknesses | Differentiator | Rating | Price / Model |
|---|---|---|---|---|---|
| [Competitor 1] | | | | ⭐ __/5 | |
| [Competitor 2] | | | | ⭐ __/5 | |
| 🏆 THIS PRODUCT | | | | | |

### 6.3 Product Positioning

| Field | Content |
|---|---|
| Unique Value Proposition | [What makes this product unique and irreplaceable?] |
| Positioning Statement | "For [target user] who is [pain point], [AppName] is the only [category] [differentiator], unlike [alternative]." |

## Section 7 — PRODUCT GOALS & OKRs

> Purpose: Define "success". Every feature decision must trace back here. Framework: North Star + OKR.

### 7.1 North Star Metric

| ⭐ North Star Metric | [The single metric reflecting core value — e.g. "meaningful connections / week"] |
|---|---|
| 🎯 Target (6 months) | [Specific value, e.g. 3 connections/week for 60% of active users] |
| 📏 Measurement | [Exact definition: formula, measurement tool, reporting frequency] |
| 🔗 Tied to OKR | [Which OKR does this North Star Metric drive?] |

### 7.2 OKRs (Objectives & Key Results)

| # | Objective / Key Result | Target | Deadline |
|---|---|---|---|
| O1 | [Objective: qualitative, inspiring goal] | | [Q? 20??] |
| KR1.1 | [Quantitative Key Result — Baseline → Target] | [X% → Y%] | [Date] |
| KR1.2 | [Key Result 2] | | [Date] |
| O2 | [Objective 2] | | [Q? 20??] |
| KR2.1 | [Key Result] | | [Date] |

### 7.3 In Scope vs Out of Scope

| ✅ IN SCOPE — WILL DO (V1) | ❌ OUT OF SCOPE — NOT DOING (this round) |
|---|---|
| • [Feature/capability in scope] / • [Feature in scope] / • [Feature in scope] | • [Feature → Phase 2 — clear reason] / • [Feature → out of scope — reason] / • [Feature → business decision — reason] |

## Section 8 — TECH STACK

> Purpose: Decide technology before the first sprint starts. Every team member must agree with this table. The "Reason" column records the decision trail for architecture review.

| Layer | Technology | Version / Details | Reason |
|---|---|---|---|
| Language | Swift 6 (strict concurrency) | Swift 6.x — No new Obj-C code | Type safety, actor isolation, compile-time data race detection |
| UI Framework | SwiftUI (iOS 17+) | @Observable, NavigationStack | Declarative, live preview, state-driven, native integration |
| Architecture | MVVM + Clean Architecture | Protocol-first, Domain/Data/Feature/UI layers | Testability, separation of concerns, scalability |
| Persistence | SwiftData | @Model, #Predicate, CloudKit sync | Native iOS 17+, type-safe queries, zero boilerplate |
| Navigation | AppRoute enum | All destinations type-safe — Section 12.1 | Zero string-based navigation, compile-time route validation |
| State Management | ViewState<T: Equatable> | idle/loading/loaded/empty/error | Exhaustive state, no implicit nil, consistent loading UX |
| Error Handling | AppError enum | LocalizedError, isRetryable — Section 9.4 | Consistent error taxonomy, typed recovery actions |
| Dependency Injection | @Environment(AppDependencies.self) | Not singleton — Section 13.2 | Testable, replaceable mocks, no global state |
| Concurrency | Swift Concurrency | async/await, Actor, Task groups | Compile-time data race safety, structured concurrency |
| Networking | URLSession (native) | [Alt: Alamofire if complex OAuth needed] | No 3rd-party overhead for standard REST/GraphQL cases |
| Security | KeychainManager + AppLogger | OSLog .private for PII — Section 20 | Apple-native, OWASP MASVS Level 1 compliant |
| Motion / Animation | AppMotion.swift (generated) | Spring + Duration tokens — Section 14 | Single source of truth for animation system, Claude Code generates |
| Analytics | AnalyticsService protocol | AnalyticsEvent enum — Section 21 | Protocol-based, swappable implementation (Firebase / Amplitude) |
| Crash Reporting | [Firebase Crashlytics / Sentry] | | Xcode Organizer + 3rd-party for stack trace detail |
| Testing | Swift Testing (@Test, #expect) | ≥ 80% coverage Domain + ViewModel | Modern Swift-native test framework, parallel execution |
| Localization | String Catalog (.xcstrings) | String(localized:) everywhere; RTL tested | Type-safe strings, Xcode-native, merge-friendly format |
| CI/CD | [Xcode Cloud / Fastlane + GH Actions] | Auto-build, test, deploy on PR | Catch regressions before merge, consistent build environment |
| Feature Flags | FeatureFlags.swift (enum) | Persisted in Keychain — Section 21.3 | A/B tests survive reinstall, type-safe flag access |
| Accessibility | Full VoiceOver + Dynamic Type | reduceMotion respected — Section 19 | Apple HIG + WCAG AA + 1B potential users + App Store 5.1.1 |

## Section 9 — DOMAIN MODEL

> Single source of truth for data structure, state transitions, business rules, and error handling. Gate 2 + Gate 4 check this section.

### 9.1 Entities

> ⚠️ Every entity must have all fields with Swift type, constraints, and a security tag. PII fields MUST have .allowsCloudEncryption or a Keychain annotation.

| Entity | Key Attributes (name: SwiftType, constraint, security) | Relationships |
|---|---|---|
| [EntityName] | id: UUID (PK, unique — security: public) / name: String (required, max:100 — security: public) / createdAt: Date (default: .now — security: public) / email: String? (optional — security: encrypted) / authToken: String? (credential — security: Keychain(.authToken)) / status: [StatusEnum] (see 9.2) | → [OtherEntity] (1:many, cascade delete) / → [AnotherEntity] (many:1, nullify) |
| [Add entity] | | |

### 9.2 State Machines

> ⚠️ Every entity with a status/state field MUST have a state machine. Every unhandled event → throws AppError. No silent ignore.

| [EntityName] States | Specification |
|---|---|
| Valid States | [draft / pending / active / rejected / cancelled / completed] — must be exhaustive |
| Transitions | (draft) × [submit] → pending [guard: name != nil AND items.count > 0] / (pending) × [approve] → active [guard: reviewedBy != nil] / (pending) × [reject] → rejected [side effect: send push notification] / (active) × [cancel] → cancelled [guard: cancellableUntil > Date.now] |
| Terminal States | [rejected, cancelled, completed] — no transitions out |
| Invalid Transition | throw AppError.validationFailed(field: "status", reason: "Cannot transition from [X] to [Y]") |

### 9.3 Domain Rules

> ⚠️ Every rule MUST have all 6 components. A rule missing a component = Gate 2 FAIL. "None" is a valid value for Exception.

| Rule ID | Component | Content |
|---|---|---|
| R-1.1.1 | Rule Name | [Short rule name] |
| | Trigger | [Exact condition — event / state / time that triggers this rule] |
| | Pre-cond | [Condition that must be TRUE. If violated → which AppError case?] |
| | Behavior | [Deterministic: formula / ordered steps / lookup table — not ambiguous] |
| | Post-cond | [Guaranteed state after execution — verifiable contract] |
| | Exception | [Every known deviation + handling. If none: "None"] |
| | Test ID | [UT-XXX — maps to the AC that verifies this rule] |
| R-1.1.2 | [Add Rule] | |

### 9.4 Error Taxonomy

> ⚠️ Every error maps to an AppError case. User messages = FINAL copy — do NOT use a placeholder. "Show error" is NOT a recovery action.

| Code | Trigger | AppError case + User Message (final) + Recovery Action | Log | Gate |
|---|---|---|---|---|
| ERR-AUTH-001 | Token expired / 401 | .unauthorized / Msg: "Your session has expired. Please log in again." / Recovery: → LoginView, clear Keychain token | WARN | G-06 |
| ERR-NET-001 | No connectivity | .networkUnavailable / Msg: "No network connection." / Recovery: Retry button + orange offline banner | INFO | G-06 |
| ERR-VAL-001 | Required field empty | .validationFailed(field:reason:) / Msg: "Please enter [field name]." / Recovery: Scroll to field + red border + error icon | INFO | G-06 |
| ERR-SYN-001 | CloudKit sync conflict | .syncConflict(entityId:) / Msg: "This data was just updated from another device." / Recovery: Show diff view + let user pick a version | WARN | G-06 |
| [Add codes] | | | | |

## Section 10 — DATA MODEL (SwiftData)

> Code-ready schema. Fields must match Section 9.1 entities 100%. Every PII/credential/financial field MUST have a security annotation.

> ⚠️ NEVER LOG combos must be explicitly declared. NEVER log the id+email combo, authToken, or payment details.

### 10.1 @Model — [EntityName]

```swift
@Model
final class [EntityName]: Identifiable {
  @Attribute(.unique) var id: UUID         // PK — security: public
  var name: String                          // required, max:100 — security: public
  var email: String?                        // optional — security: .allowsCloudEncryption
  var authToken: String?                    // credential — security: Keychain(.authToken)
  var status: [StatusEnum]                  // see State Machine 9.2
  var createdAt: Date                       // default: .now — security: public
  var updatedAt: Date                       // auto-update — security: public
  @Relationship(deleteRule: .cascade)
  var items: [ChildEntity] = []

  // NEVER LOG: id+email combo, authToken, payment details, PII combinations
}

// → Add one @Model block per entity in Section 9.1
// → Field names must be exact Swift camelCase identifiers
```

### 10.2 KeychainKey Enum

> ⚠️ Every Keychain access MUST use a KeychainKey enum case. Raw string literals = FORBIDDEN throughout the codebase.

```swift
enum KeychainKey: String {
  case authToken    = "com.[app].authToken"
  case refreshToken = "com.[app].refreshToken"
  case userId       = "com.[app].userId"
  // Add ALL keys — NEVER use raw strings elsewhere
}
```

## Section 11 — FUNCTIONAL REQUIREMENTS

| Priority | Definition |
|---|---|
| P0 | MVP blocking — must ship. App cannot release if any P0 AC fails. |
| P1 | Important — should ship in V1 if capacity allows. |
| P2 | Nice-to-have — does not block release. |
| P3 | Future — roadmap item, not in V1 scope. |

> Gate G-07: Every P0 feature MUST have ACs for all 12 edge cases: EMPTY_STATE │ OFFLINE │ BOUNDARY │ CONCURRENT │ PERMISSION │ ERROR_RECOVERY │ ANIMATION │ MEMORY_PRESSURE │ UNSAVED_CHANGES │ INTERRUPTED_FLOW │ DEEP_LINK │ RTL_LAYOUT

### EPIC [E01] — [Epic Name]

> Epic = a group of features solving one large user need. Tied to a specific OKR. Each PRD typically has 3–7 epics.

| Epic Field | Content |
|---|---|
| Epic Goal | [Specific goal — which OKR is this tied to? Which KR does this epic drive?] |
| Epic KPI | [Success metric — numeric, measurable, time-bound] |
| Domain Rules | [R-X.Y.Z: Name │ R-X.Y.Z: Name — list all related rules from Section 9.3] |

#### Feature [E01-F01] — [Feature Name]

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a [user type], I want to [action] so that I can [result/benefit] | 🔴 P0 | M |
| Context | [Usage context, preconditions, related business rule] | | |
| Domain Rule Ref | Rule R-[X.Y.Z] → enforced in ViewModel.[methodName]() / AppError: AppError.[case] on failure | | |
| API Contract | [Link to OpenAPI/Swagger spec or endpoint description: METHOD /api/v1/path — auth required: YES/NO] ← v6.0 IMPROVEMENT | | |
| Acceptance Criteria | AC1 [Test ID: UT-F001-01] P0 Edge: EMPTY_STATE / Given [system state + data preconditions — use real values] / When [a single user action OR a single system event — not compound] / Then [measurable outcome: exact UI state / data change / route / error text] [+ secondary: animation preset / haptic / skeleton / element state] / AC2 [UT-F001-02] P0 Edge: OFFLINE — [Given/When/Then for offline] / AC3 [UT-F001-03] P0 Edge: BOUNDARY — [min/max values, limits] / AC4 [UT-F001-04] P0 Edge: CONCURRENT — [race condition, simultaneous] / AC5 [UT-F001-05] P0 Edge: PERMISSION — [denied/restricted/not-determined] / AC6 [UT-F001-06] P0 Edge: ERROR_RECOVERY — [recovery after error] / AC7 [UT-F001-07] P0 Edge: ANIMATION — [tokens match Section 14, reduceMotion alt] / AC8 [UT-F001-08] P0 Edge: MEMORY_PRESSURE — [low memory warning] / AC9 [UT-F001-09] P0 Edge: UNSAVED_CHANGES — [dirty state guard] / AC10 [UT-F001-10] P0 Edge: INTERRUPTED_FLOW — [app backgrounded mid-task] / AC11 [UT-F001-11] P0 Edge: DEEP_LINK — [correct state restoration] / AC12 [UT-F001-12] P0 Edge: RTL_LAYOUT — [Arabic locale mirrors correctly] | | |
| UI Spec | Element / Component / Behavior / Animation / Haptic — [Button Name] / PrimaryButtonStyle / Submits if valid / AppMotion.buttonPress / impact(.light) — [List] / LazyVStack / Stagger appear / AppMotion.listItemAppear / — — [Success State] / checkmark SF Symbol / On save complete / AppMotion.successBounce / notification(.success) | | |
| Figma | [https://figma.com/... — link to the exact frame, not a folder] | | |
| Dependencies | [Which feature/API/system does this feature depend on? → track in Section 24.2] | | |

> → Repeat the Feature block for each feature in the Epic (F02, F03...). Typically 3–8 features/epic.
> → Repeat the EPIC block for each epic (E02, E03...). Typically 3–7 epics per app.
> → Every P0 feature MUST have all 12 edge case ACs before passing Gate G-07.

## Section 12 — SCREENS & NAVIGATION

> Gate G-09: Every screen MUST have an AppRoute enum case. NO string-based NavigationLink anywhere in the codebase.

### 12.1 AppRoute Enum

> ⚠️ ALL destinations = AppRoute enum cases. String-based NavigationLink = immediate Gate G-09 FAIL.

```swift
enum AppRoute: Hashable {
  case home
  case [feature](id: UUID)
  case [featureDetail](id: UUID, context: String)
  case settings
  case onboarding(step: OnboardingStep)
  case profile(userId: UUID)
  // Add ALL destinations — no string routes anywhere in the codebase
}
```

### 12.2 Screen Inventory

| Screen | AppRoute | ViewModel | Entry Points | P0 ACs |
|---|---|---|---|---|
| Home | .home | HomeViewModel | App launch, tab bar re-tap | AC1,AC2 |
| [Feature] | .[feature](id:) | [Feature]ViewModel | HomeView tap, deep link | AC1–AC12 |
| Settings | .settings | SettingsViewModel | Nav bar button | AC8 |
| Onboarding | .onboarding(step:) | OnboardingViewModel | First launch only | AC1–AC6 |
| [Add screens] | | | | |

### 12.3 Navigation Flow

> ⚠️ Specify push vs modal for EVERY transition. Back button label declared per screen. Sheet/Modal → spec in Section 16.5.

| # | Flow | Presentation | Back Label | Notes |
|---|---|---|---|---|
| 1 | Launch → Home → [Feature] → Detail | push → push | [Feature] / "Home" | Standard NavigationStack push |
| 2 | Home → Onboarding (first launch) | .fullScreenCover | N/A | Cannot dismiss by swipe |
| 3 | Home → Settings | .sheet(.medium, .large) | N/A | Dismiss: swipe-down or "Done" |
| [Add] | | | | |

## Section 13 — REUSABLE COMPONENT CATALOG

> Gate G-08: Every UI pattern used ≥2 times MUST be in this section. New tokens NOT added mid-sprint.

### 13.1 UI Components

> ⚠️ Every component MUST have complete: Protocol, Variants, States, and Accessibility spec. Missing accessibility = Gate G-12 FAIL.

| Component | Protocol / Type | States | Accessibility / Notes |
|---|---|---|---|
| PrimaryButtonStyle | ButtonStyle | isLoading: Bool, isDisabled: Bool | label=action verb; hint=nil; trait=.button |
| SecondaryButtonStyle | ButtonStyle | isDisabled: Bool | Same pattern as Primary |
| SkeletonView | View | phase: CGFloat (shimmer 0→1) | isAccessibilityElement=false (decorative) |
| EmptyStateView | View | appeared: Bool | label=headline; hint=CTA desc; trait=.staticText |
| ErrorStateView | View | single state | label=error desc; hint="Double-tap to retry" |
| ToastView | View | isVisible: Bool, message: String, style: .success/.warning/.error | Dismissed after 4s; VoiceOver announce on appear |
| ConfirmationDialog | View | isPresented: Bool | Alert trait; destructive button last always |
| [Add component] | | | |

### 13.2 Service / Repository Protocols

| Protocol | Key Methods | Impl Class | Mock Class / Injected via |
|---|---|---|---|
| [Name]Repository | fetchAll() / fetch(id:) / save(_:) / delete(id:) → Result<T, AppError> | [Name]RepositoryImpl | Mock[Name]Repository / AppDependencies.[name]Repository |
| [Name]UseCase | execute(...) → Result<Output, AppError> | [Name]UseCaseImpl | Mock[Name]UseCase / AppDependencies.[name]UseCase |
| AnalyticsService | track(_ event: AnalyticsEvent) | [Provider]AnalyticsService | MockAnalyticsService / AppDependencies.analytics |
| PushNotificationService | requestPermission() / schedule(_:) / cancel(id:) | APNsService | MockPushService / AppDependencies.push |

## Section 14 — MOTION LANGUAGE & EMOTION CONTRACT

> Gate G-03: Every AppMotion token referenced in Features (Section 11) MUST have a definition here FIRST. New tokens mid-sprint = FAIL.

### 14.1 Spring Tokens — AppSpring

> ⚠️ Do NOT use Animation.easeInOut / linear for transitions. Every transition MUST reference an AppMotion token.
>
> ★ v6.3 — **FILL THESE FROM Section 0.5.5, do not ship the reference column.**
> Until v6.3 this table shipped with all six spring constants hardcoded and
> unbracketed, while Section 0.3's colours were bracketed `[e.g. 1B4F8A]`. The
> effect: colour was per-app, and motion was identical in every PRD this generator
> produced. Gate G-14 checked motion personality for *consistency* with values the
> template had already fixed, so it passed while nothing varied.
>
> The reference column below is the **calm-trustworthy / gentle-fluid** baseline.
> Adjust dampingFraction toward the personality chosen in 0.5.5:
> snappy & confident → lower damping (0.6-0.75) · gentle & fluid → higher (0.85-0.92)
> · playful & bouncy → success/card springs visibly below 0.6.
> If your table is byte-identical to the reference column, you have not made a
> decision — say so explicitly and justify why the baseline is right for this app.

| Token | Value (.spring(...)) — FILL | Reference baseline (gentle & fluid) | Use Case |
|---|---|---|---|
| AppSpring.navigation | [response: __ / dampingFraction: __ / blendDuration: 0] | 0.4 / 0.86 / 0 | NavigationStack push/pop, screen-level transitions |
| AppSpring.card | [response: __ / dampingFraction: __ / blendDuration: 0] | 0.35 / 0.80 / 0 | Card expand/collapse, detail presentation |
| AppSpring.button | [response: __ / dampingFraction: __ / blendDuration: 0] | 0.3 / 0.6 / 0 | Button press scale effect |
| AppSpring.list | [response: __ / dampingFraction: __ / blendDuration: 0] | 0.45 / 0.85 / 0 | List item appear stagger, reorder |
| AppSpring.modal | [response: __ / dampingFraction: __ / blendDuration: 0] | 0.5 / 0.88 / 0 | Sheet/modal present/dismiss |
| AppSpring.success | [response: __ / dampingFraction: __ / blendDuration: 0] | 0.4 / 0.5 / 0 | Success/completion — celebratory bounce |
| **Derivation note** | [one sentence: which personality from 0.5.5 produced these numbers] | — | — |

### 14.2 Duration Tokens — AppDuration

| Token | Value | Use Case |
|---|---|---|
| AppDuration.instant | 0.1s | Haptic feedback visual echo, toggle state |
| AppDuration.fast | 0.2s | Icon swap, color change, opacity fade (decorative) |
| AppDuration.standard | 0.3s | Most transitions — default for un-specified animations |
| AppDuration.deliberate | 0.45s | Onboarding reveals, feature introductions — allow user to perceive meaning |
| AppDuration.skeleton | 1.6s looped | Skeleton shimmer cycle — do NOT use for content transitions |

### 14.3 Named Presets — AppMotion

| Preset Name | Spring + Duration | Scope / Use | Haptic Pair |
|---|---|---|---|
| AppMotion.screenEnter | AppSpring.navigation / AppDuration.standard | NavigationStack push destination | none |
| AppMotion.screenExit | AppSpring.navigation / AppDuration.standard | NavigationStack pop source | none |
| AppMotion.listItemAppear | AppSpring.list + stagger [__]s (baseline 0.04) ★ v6.3 | LazyVStack items; max 6 staggered | none |
| AppMotion.buttonPress | AppSpring.button scaleEffect([__], baseline 0.96) ★ v6.3 | All tappable elements | impact(.light) |
| AppMotion.successBounce | AppSpring.success scaleEffect(1.2→1.0) | Save/submit complete states | notification(.success) |
| AppMotion.skeletonShimmer | AppDuration.skeleton linear loop | ALL loading states (never spinner for content) | none |
| AppMotion.errorShake | Custom keyframe ±8pt / 0.4s | Validation error on submit attempt | notification(.error) |
| AppMotion.confettiBurst | Particle system / AppDuration.deliberate | Milestone/achievement unlocked. ★ v6.3 — DELETE THIS ROW if confetti is wrong for this app's register (it is wrong for clinical-precise and editorial-elegant). Do not ship it by default | notification(.success) |

### 14.4 Motion Hierarchy Rules

> 7 mandatory rules. Violating any rule = rejected in Design Review.

| # | Rule | Enforcement |
|---|---|---|
| H-01 | Single Source of Truth | AppMotion.swift is generated from PRD Section 14. Do NOT edit the file manually. Do NOT define animations inline in Views. |
| H-02 | No Direct Animation API | FORBIDDEN: .animation(.easeIn), Animation.linear, withAnimation { }. USE ONLY: .animation(AppMotion.xxx, value: state) |
| H-03 | Max 3 Elements Animated | Maximum 3 elements animated simultaneously per screen. Exceeding this = code smell, needs design review. |
| H-04 | Reduce Motion Required | @Environment(\.accessibilityReduceMotion) MUST be present in every View using a spring/keyframe. Fallback = .opacity transition. |
| H-05 | Stagger Max 6 | List stagger cap: 6 items. Items 7+ appear instantly. Prevents visual clutter on large datasets. |
| H-06 | Haptic-Motion Sync | Haptic must MATCH the visual moment (not before, not after). Use the pairs table in Section 14.3. |
| H-07 | No Spinner for Content | ProgressView spinner = FORBIDDEN for content loading. MANDATORY: SkeletonView. Spinner ONLY for background operations. |

### 14.5 Screen Animation Contracts

> ★ v6.3 — **G-03 now fails if this table still contains `[Add screen pair]`.** One
> row per real screen transition in Section 12.2's inventory, minimum. 14.5/14.6/14.7
> are the only per-app tables in this whole section; shipping them as stubs while
> 14.1-14.4 are fully specified is exactly backwards.

| Screen → Destination | Enter Preset | Exit Preset + Empty State |
|---|---|---|
| [Screen A] → [Screen B] | AppMotion.screenEnter | AppMotion.screenExit / Empty: AppMotion.listItemAppear on placeholder |
| [Screen] → Sheet/Modal | System sheet (Spring.modal) | Swipe-down / "Done" dismiss |
| [Add screen pair] | [Add screen pair] | [Add screen pair] |

### 14.6 Empty State Contracts

> ★ v6.3 — one row per screen that can be empty. G-03 fails on a remaining
> `[Add screen]`. "Final copy" means the exact string that ships, not a description.

| Screen | Illustration | Headline (final copy) | CTA |
|---|---|---|---|
| [Screen] | [SF Symbol / custom — specify name] | ["Final copy — not a placeholder"] | ["CTA label" → destination] |
| [Add screen] | [Add screen] | [Add screen] | [Add screen] |

### 14.7 Emotion Moments

> Emotion Moments = moments requiring special motion because of emotional impact. Do NOT use for functional transitions.

| Moment / Trigger | Target Emotion | Motion Sequence | Fallback (reduceMotion) |
|---|---|---|---|
| First value moment | accomplished + proud | checkmark draw → successBounce → confettiBurst | instant checkmark + color flash |
| Streak milestone | proud + celebrated | count-up animation + confettiBurst + notification(.success) | number change + color highlight |
| [Add moment] | [Add moment] | [Add moment] | [Add moment] |

## Section 15 — UX & DESIGN REQUIREMENTS

> 7 Design Principles + HIG Compliance Checklist + Design System. This section is the compass for every UI decision. MUST be complete before Phase 3.

### 15.1 Design Principles (7 immutable principles)

| # | Principle | Definition & Enforcement |
|---|---|---|
| DP-1 | Clarity First | User doesn't need to read to understand. Primary action always visually dominant. If a label is needed to explain it → redesign. |
| DP-2 | Emotional Precision | Every interaction has a defined target emotion. "Nice" or "clean" are not valid emotion targets. |
| DP-3 | Trust through Consistency | Identical patterns MUST behave identically. Token deviation = design review required. |
| DP-4 | Progressive Disclosure | Only show what's needed, when needed. Every screen with >3 decisions MUST have a Progressive Disclosure plan in Section 5.4. |
| DP-5 | Forgiveness by Default | Every destructive action requires confirmation. Undo exposed where feasible. NEVER penalize the user for exploring. |
| DP-6 | Performance as UX | Skeleton instead of spinner. 0 janky scroll. Visible frame drop = P0 bug, not an enhancement. |
| DP-7 | Accessible by Default | Accessibility is not an afterthought. VoiceOver, Dynamic Type, Reduce Motion designed before code. |

### 15.2 HIG Compliance Checklist

> ★ NEW v6.0 IMPROVEMENT: Added a Status column (✅/🔄/❌/N/A) to use as a real review checklist in Design Review.

| HIG Area | Requirement | Status | Gate |
|---|---|---|---|
| Navigation | NavigationStack with type-safe AppRoute enum. Do NOT use deprecated NavigationView. Back button label declared per screen. | 🔄 | G-09 |
| Tab Bar | 3–5 tabs. Tab icon SF Symbol weight matches. Re-tap scrolls to top. Badge count cap: 999+. | 🔄 | G-10 |
| Typography | Text style system: .largeTitle → .caption2. Do NOT hardcode font sizes. Test Dynamic Type at xSmall and AX5. | 🔄 | G-12 |
| Color | Semantic color assets (adaptable for Dark Mode). Do NOT hardcode hex. Contrast **≥ 5.0:1** (★ v6.4 — above the 4.5:1 AA floor; the runtime audit rejects near-misses). ≥ 7:1 AAA preferred. | 🔄 | G-12 |
| Spacing | 4pt base grid. Safe area insets respected (.safeAreaInset). Home indicator clearance minimum 34pt. | 🔄 | G-10 |
| Touch Targets | Minimum 44×44pt for every interactive element. SF Symbol minimum scale: medium. **★ v6.4 — keep this explicit:** Apple's `.hitRegion` audit does NOT enforce 44pt (a 30×30pt control passes it), so this line and the framework's static FW-12 scan are the only things that catch it. | 🔄 | G-12 |
| Gestures | Swipe-back not overridden. Long-press does not surprise the user. Context menu preview per HIG spec. | 🔄 | G-10 |
| Dark Mode | Every screen tested in Dark Mode + Light Mode. Sufficient color contrast in both modes. Image assets have a dark variant. | 🔄 | G-11 |
| Dynamic Island / Live Activity | If applicable: compact / minimal / expanded states all spec'd. Timeline strategy in Section 17. | 🔄 | G-11 |
| Loading States | Skeleton instead of spinner for content. ProgressView only for background ops. NO empty white screen. | 🔄 | G-08 |

> Status: ✅ Done │ 🔄 In Progress │ ❌ Blocked │ N/A Not Applicable

### 15.3 Design System

| Asset / Token | Source / Link / Specification |
|---|---|
| Figma Design System | [Figma link — page "Design System" or a separate file] |
| Color Tokens | [Link to Assets.xcassets / Figma Color Styles] — semantic naming: colorPrimary, colorBackground, colorTextPrimary... |
| Typography Scale | [SF Pro Text / SF Pro Display / Custom Font] — Figma text styles map to SwiftUI Text modifiers |
| Icon Library | [SF Symbols 5+ primary] — Custom icons: [link to Figma icon page] |
| Spacing Tokens | 4 / 8 / 12 / 16 / 24 / 32 / 48 / 64pt — enum Spacing in DesignSystem.swift |
| Component Library | [Figma Component page link] — maps 1:1 with the Section 13 component catalog |
| **Heading weight + tracking** (Phase 2M) ★ v6.3 | [from Section 0.5.4 — e.g. SF Pro Display · Semibold · tight] |
| **Body weight** (Phase 2M) ★ v6.3 | [from Section 0.5.4 — e.g. SF Pro Text · Regular] |
| **SF Symbols weight — ONE value app-wide** (Phase 2M) ★ v6.3 | [.light / .regular / .medium / .semibold]. Mixing weights across screens is a G-14 failure unless justified by active-vs-inactive state |
| **Dark Mode strategy** (Phase 2M) ★ v6.3 | [true-black OLED / elevated-dark surface tiers] — from Section 0.5.3 |
| **Depth & elevation tiers** (Phase 2M) ★ v6.3 | [which tier carries shadow/blur, which are flat] — from Section 0.5.6 row 1 |
| **Density decision** ★ v6.3 | [compact / comfortable / spacious] → rowHeight [N]pt, sectionGap [N]pt. The build framework generates AppTheme.swift from these two numbers |

## Section 16 — INTERACTION CHOREOGRAPHY

> Gate G-10: Every list, form, sheet, gesture must have a spec in this section. Missing spec = implementation cannot start.

### 16.1 Gesture Vocabulary

| Gesture | Scope | Behavior & Conflicts |
|---|---|---|
| Tap | All tappable | buttonPress animation + haptic. Debounce 300ms prevents double-fire. |
| Long-press | Context menus | 0.4s threshold. Preview = destination screen at 0.7 scale. Context menu per HIG. Do NOT use for primary discovery. |
| Swipe (horizontal) | List items | Leading: [positive action]. Trailing: [destructive]. Do NOT override system swipe-back. Spring snap threshold: 50% width. |
| Pull-to-refresh | Scrollable lists | threshold: 80pt. Success: ✓ icon + notification(.success) + 1.2s delay before dismiss. No spinner. |
| Pinch/zoom | [Image viewer] | Scale: 0.5×–5×. Double-tap: fit/fill toggle. Dismiss: pinch to original scale. |
| [Add gesture] | [Add gesture] | [Add gesture] |

### 16.2 List Swipe Actions

| List | Leading Action | Trailing Action(s) |
|---|---|---|
| [Screen] list | SF: [symbol] / color: [green] / label: ["Action"] / haptic: [impact.medium] | Destructive: SF:trash / color:red / label:"Delete" / confirm:required / Secondary: [optional] |
| [Add list] | [Add list] | [Add list] |

### 16.3 Keyboard & Form Handling

| Rule | Specification |
|---|---|
| Avoid | FORBIDDEN: keyboard overlapping content. MUST use .scrollDismissesKeyboard(.interactively) + ScrollView padding. |
| Focus | First field: .focused(_:) on appear. Tab order: SubmitLabel(.next) leads to the next field. Last field: SubmitLabel(.done). |
| Toolbar | Every form has .toolbar { ToolbarItem(.keyboard) } with "Close" / "Done". Always shown, never hidden. |
| Validation | Inline (real-time) after 300ms debounce OR onBlur. Summary only after submit. Red border + icon + text below field. |
| Submit | Submit button: loading state (ProgressView spinner replaces text) → success/error. Disabled during loading. Re-enabled on error. |

### 16.4 Form Submission Flow

| State | UI / Behavior |
|---|---|
| Idle | Submit button enabled if all required fields are valid. Pending validation = disabled. |
| Loading | Submit button → ProgressView. Form fields read-only. Prevent double submit. No back navigation. |
| Success | AppMotion.successBounce + haptic.notification(.success) → navigate / dismiss / inline success state within 800ms. |
| Error | AppMotion.errorShake + haptic.notification(.error) → inline error message. Submit re-enabled. Do NOT clear the form. |

### 16.5 Sheet / Modal Presentation

| Type | Condition | Dismiss / Behavior |
|---|---|---|
| .sheet | [When to use] | detents: [.medium, .large]. interactiveDismissDisabled: [true/false]. If dirty: ConfirmationDialog. |
| .fullScreenCover | [When — e.g., Onboarding, Login, Camera] | Cannot swipe to dismiss. MUST have an explicit close button (.x) or final-step dismiss. |
| .alert | System errors, critical confirmations | Max 2 actions. Destructive action: .destructive role. Cancel last. |
| .confirmationDialog | Destructive action confirmation | Destructive button: .destructive role. Cancel: always included. Not the default. |

## Section 17 — NATIVE iOS INTEGRATION

> Gate G-11: Deep links, push notifications, Spotlight must be tested successfully on a physical device before passing.

### 17.1 Navigation Bar & Title

| Screen | Navigation Title | Display Mode / Right Items |
|---|---|---|
| [Screen] | ["Exact title string"] | [.large / .inline] │ Right: [Button label] |
| [Add] | [Add] | [Add] |

### 17.2 Tab Bar

| Tab # | Icon (SF Symbol) | Label | Badge / Re-tap Behavior |
|---|---|---|---|
| Tab 1 | [house / house.fill] | ["Home"] | Badge: none / Re-tap: scroll to top |
| Tab 2 | [rectangle.stack / .fill] | ["..."] | |
| Tab 3 | [person.crop.circle / .fill] | ["..."] | |

### 17.3 Deep Links

> ⚠️ Every deep link MUST map to an AppRoute enum case. Do NOT navigate via string interpolation. Test with an iPhone restart before passing.

| URL Pattern | AppRoute Destination | Behavior / Notes |
|---|---|---|
| [app]://home | .home | Reset navigation stack to root |
| [app]://[feature]/{id} | .[feature](id: UUID(uuidString: id)!) | Pass-through even if app not running. Invalid UUID → fallback .home |
| [app]://[path] | [Add routes] | |

### 17.4 Push Notifications

| Notification ID | Trigger | Title / Body (final copy) | Tap Action |
|---|---|---|---|
| notif_[type] | [event trigger] | Title: "[final]" / Body: "[final copy — not a placeholder]" | → AppRoute.[destination] |
| [Add] | [Add] | [Add] | [Add] |

### 17.5 Spotlight Search

| Entity | Indexed Fields / Keywords |
|---|---|
| [EntityName] | title: entity.name │ contentDescription: entity.description │ keywords: ["keyword1","keyword2"] │ thumbnailData: nil |

### 17.6 Quick Actions (3D Touch / Long-press icon)

| Action | SF Symbol | Deep Link / AppRoute |
|---|---|---|
| ["[Action label]"] | [symbol.name] | AppRoute.[destination] |
| [Add] | [Add] | [Add] |

### 17.7 Widgets (WidgetKit) — if applicable

| Field | Spec |
|---|---|
| Widget Sizes | [systemSmall / systemMedium / systemLarge] — list all supported sizes |
| Timeline Strategy | [atEnd / after(date) / never] — refresh frequency + data source |
| Intent Configuration | [Static / Dynamic Intent — user customization fields if any] |

## Section 18 — ADAPTIVE LAYOUT & PLATFORM CONTRACT

> Purpose: Ensure the app works correctly on every screen size, orientation, and hardware. Test before passing Gate G-11.

### 18.1 iPad Adaptation

| iPad Scenario | Layout Behavior |
|---|---|
| Regular width (iPad) | [NavigationSplitView / columnVisibility .doubleColumn] — list master + detail side-by-side |
| Compact width (iPhone / Slide Over) | [NavigationStack single column — every screen must work standalone] |
| Multi-tasking (50/50, 1/3) | [Compact mode fallback. Ensure min content width is not clamped below < 320pt] |

### 18.2 Safe Area & Home Indicator

| Rule | Enforcement |
|---|---|
| Content insets | .safeAreaInset(edge: .bottom) for floating action buttons. Do NOT hardcode bottom padding. |
| Home indicator | Minimum 34pt clearance. .ignoresSafeArea() only for background/images. |
| Keyboard safe area | .scrollDismissesKeyboard(.interactively) + ScrollView. Form must not be covered by the keyboard. |

### 18.3 Dynamic Island

| State | Content |
|---|---|
| Compact | [If the app has a Live Activity: icon + minimal data. Otherwise: N/A] |
| Expanded | [Expanded view content + actions if Live Activity is supported] |

### 18.4 Orientation

| Screen | Portrait | Landscape |
|---|---|---|
| [Screen] | [Supported / Locked] | [Supported / Locked — adaptive layout changes] |
| [Add] | [Add] | [Add] |

## Section 19 — ACCESSIBILITY SPECIFICATION

> Gate G-12: VoiceOver order table correct per screen. 0 VoiceOver traps. Color contrast ≥ 5.0:1 (★ v6.4; 4.5:1 is the WCAG floor, not the target). "Disabled" ≠ "reduced motion". Audit on a physical device.

### 19.1 VoiceOver Reading Order

> ⚠️ "Logical VoiceOver order" is NOT a valid spec. You MUST list each element in reading order. A focus trap (a form with no escape) = P0 bug.

| Screen | VoiceOver Order (per element) | Label (exact text) | Trait |
|---|---|---|---|
| [Screen] | 1. [Element 1] / 2. [Element 2] / 3. [Element 3] | 1. "[exact label]" / 2. "[exact label]" / 3. "[action verb]" | 1. .header / 2. .staticText / 3. .button |
| [Add screen] | [Add screen] | [Add screen] | [Add screen] |

### 19.2 Dynamic Type

| Rule | Specification |
|---|---|
| Text styles | MUST use SwiftUI Text Styles (.largeTitle → .caption2). Do NOT hardcode font sizes. Test every screen at xSmall and AX5. |
| Min size | minimumScaleFactor: 0.75 ONLY when truncation breaks the layout. Prefer expanding the container. |
| lineLimit | lineLimit(nil) for content text. lineLimit(1) ONLY for labels that cannot wrap (tab bar, nav title). |

### 19.3 Color Contrast Ratios

> ★ NEW v6.0 IMPROVEMENT: Added a Disabled state — lower contrast but do NOT use a transparency trick to fake disabled.

| Element | Target (★ v6.4) | WCAG floor | Disabled Contrast | Verification Tool |
|---|---|---|---|---|
| Body text on background | **≥ 5.0:1** | 4.5:1 AA | 3.0:1 minimum | `performAccessibilityAudit(.contrast)` |
| Secondary text on background | **≥ 5.0:1** | 4.5:1 AA | 3.0:1 minimum | `performAccessibilityAudit(.contrast)` |
| Headline / Large text (≥18pt) | ≥ 3.5:1 | 3.0:1 AA large | N/A | Contrast Analyser app |
| Interactive element border | ≥ 3.0:1 | 3.0:1 (1.4.11) | N/A | Manual review |
| Error state text | **≥ 5.0:1** | 4.5:1 AA | N/A | `performAccessibilityAudit(.contrast)` |

> ★ v6.4 — the Target column is above the WCAG floor on purpose. Apple's runtime
> audit rejects near-misses: a 4.54:1 pair returns "Contrast nearly passed", and
> so does UIKit's own `.secondaryLabel` on `.systemBackground`. Specify the
> target; record the floor so a reviewer knows which number is the standard and
> which is the margin.

### 19.4 Reduce Motion

| Rule | Enforcement |
|---|---|
| Global env | @Environment(\.accessibilityReduceMotion) injected into every View using a spring/keyframe. Do NOT check inline. |
| Fallback | Every AppMotion preset MUST have a reduceMotion fallback: .opacity(isReduceMotion ? 0 : 1).animation(…) |
| ❌ FORBIDDEN | "Disabled" ≠ reduceMotion fallback. Disabled = NOT interactive, NOT transparent to fake disabled. Use .opacity(0.38) + .allowsHitTesting(false). |

### 19.5 Voice Control Labels

| Rule | Spec |
|---|---|
| Unique action labels | All actionable elements on the same screen MUST have a unique .accessibilityLabel. "Button" 3 times = FAIL. |
| Image buttons | Icon-only buttons MUST have a full .accessibilityLabel. The SF Symbol name alone is not enough. |

## Section 20 — NON-FUNCTIONAL REQUIREMENTS

> Gate G-01 (Zero Ambiguity): Every NFR must have a number + device model + measurement tool. Gate G-06 (Security Contract): Every PII field + network call must have an entry in S20.2 + S20.3.

### 20.1 Performance

> ⚠️ "Fast" / "smooth" / "OK" = immediate Gate G-01 FAIL. MUST have a number, device model, measurement tool.

| Metric | Target | Measurement Tool |
|---|---|---|
| Cold launch time (Instruments) | < 400ms on iPhone 12 (6yr device) | Time Profiler — pre-main + post-main |
| Hot launch (background→foreground) | < 200ms on iPhone 12 | Instruments Timeline |
| Scroll frame rate | ≥ 60fps sustained (ProMotion 120fps preferred) | Instruments Core Animation |
| API response (P95) | < 1000ms under normal 4G conditions | Charles Proxy / Network Monitor |
| Memory ceiling | < 150MB on iPhone 12 during peak use | Instruments Allocations |
| Crash rate | < 0.1% sessions (7-day rolling) | Xcode Organizer + Crashlytics |
| Battery drain | < 5% per 30min foreground use | Instruments Energy Log |

### 20.2 Security & Privacy Contract

> ⚠️ Gate G-06: EVERY field classified as PII / Credential / Financial MUST have an entry in this table. Missing = FAIL. Compliance: OWASP MASVS L1 + GDPR Art.25 + PDPA.

| Field / Data | Classification | Storage Method | Logging Policy / Clear on Logout |
|---|---|---|---|
| authToken | Credential | Keychain(.authToken) | NEVER LOG. Clear on logout. |
| email | PII | SwiftData .allowsCloudEncryption | OSLog .private. Clear on logout. |
| userId | PII | Keychain(.userId) | OSLog .private. |
| paymentDetails | Financial PII | NEVER store — forward to StoreKit/Stripe only | NEVER LOG. PCI DSS compliant. |
| displayName | Public | SwiftData (not encrypted) | Safe to log. |
| [Add field] | [Add field] | [Add field] | [Add field] |

> Classification: Credential | PII | Financial PII | Sensitive (health/location) | Public

### 20.3 Network Security

| Endpoint / Base URL | Auth | Cert Pinning | Timeout / Cache Policy |
|---|---|---|---|
| [api.domain.com] | Bearer JWT (Keychain) | SHA-256 pin: [hash] | connect:10s / request:30s / cache:.reloadIgnoringCache |
| [cdn.domain.com] | None (public CDN) | No pinning | connect:5s / cache:.returnCacheDataElseLoad |
| [Add endpoint] | [Add endpoint] | [Add endpoint] | [Add endpoint] |

> TLS 1.2+ enforced via App Transport Security. NSAllowsArbitraryLoads = false (mandatory). Any exception must be clearly documented with a reason.

### 20.4 Privacy Manifest (PrivacyInfo.xcprivacy)

| API Category | APIs Used / Purpose |
|---|---|
| NSPrivacyAccessedAPITypes | [UserDefaults / FileTimestamp / DiskSpace / SystemBootTime — list ALL used APIs] |
| NSPrivacyCollectedDataTypes | [Email / Usage Data / Crash Data — list with NSPrivacyCollectedDataTypePurposes] |
| NSPrivacyTrackingUsage | [true / false] — if true: NSPrivacyTrackingDomains must be listed in full |

### 20.5 Scalability & Reliability

| Metric | Target | Implementation Strategy |
|---|---|---|
| Concurrent users | [X users] | [Horizontal scaling / CDN / connection pooling] |
| Data volume per user | [Y MB average] | SwiftData pagination #Predicate with fetch limit. Do NOT load all records. |
| Offline capability | [Full / Partial / Read-only] | [SwiftData local cache strategy — specify which data is available offline] |
| API SLA | [99.9% / 99.5%] | [Retry strategy: 3 attempts, exponential backoff 2^n seconds] |

### 20.6 Localization & i18n

| Category | Specification |
|---|---|
| Languages V1 | [en-US (primary) │ [other locale] (secondary)] — list all locales in V1 |
| String Catalog | String(localized:) everywhere. Do NOT use literal strings in Views. Xcode .xcstrings auto export/import. |
| RTL Support | @Environment(\.layoutDirection). Every HStack → leading/trailing, not left/right. Test with an Arabic locale. |
| Date/Number Format | .formatted() with a locale-aware FormatStyle. Do NOT use DateFormatter directly. |
| String Freeze Date | [Date] — after this date: do NOT add new strings without a translation. |

## Section 21 — ANALYTICS & INSTRUMENTATION

> Gate G-13: Every P0 event must fire in the dashboard BEFORE passing. Funnel visible. A/B hooks connected to FeatureFlags.swift.

### 21.1 Event Taxonomy

> ⚠️ Every analytics event MUST use an AnalyticsEvent enum case. Raw string tracking = FORBIDDEN. Event names snake_case, immutable after V1 launch.

| Event Name | Trigger | Properties (key: type — definition) |
|---|---|---|
| app_opened | App foreground | source: String (push_notification \| direct \| deep_link), session_id: UUID |
| onboarding_step_completed | Per onboarding step | step: Int (1–N), step_name: String, duration_ms: Int |
| onboarding_completed | Final onboarding step | total_duration_ms: Int, steps_skipped: Int |
| [feature]_created | User saves [entity] | [entity_id]: UUID, [type]: String, created_at: ISO8601 |
| [feature]_viewed | Screen appear | [entity_id]: UUID, source: String (tab \| deep_link \| push) |
| purchase_initiated | User taps buy | product_id: String, price_usd: Double, currency: String |
| purchase_completed | StoreKit confirmation | product_id: String, transaction_id: String, price_usd: Double |
| error_occurred | AppError thrown | error_code: String (ERR-XXX-000), screen: String, is_retryable: Bool |
| feature_flag_exposure | A/B flag evaluated | flag_name: String, variant: String, user_id: UUID |
| [Add event] | | |

### 21.2 Conversion Funnels

| Funnel | Steps | Drop-off Alerts |
|---|---|---|
| Activation Funnel | app_opened → onboarding_completed → [first_value_action] | Alert if step completion < target% |
| Purchase Funnel | [upsell_viewed] → purchase_initiated → purchase_completed | Alert if conversion < target% |
| [Custom Funnel] | [Add steps] | |

### 21.3 Feature Flags & A/B Tests

| Flag Name | Variants | Hypothesis |
|---|---|---|
| FeatureFlags.[flagName] | [control / treatment_a] | [Hypothesis: "Users exposed to [variant] will [behavior] more than [control] because [reason]"] |
| [Add flag] | | |

## Section 22 — RETENTION & ENGAGEMENT MECHANICS

> Every mechanism must genuinely serve user goals. Dark patterns, manipulative techniques = STRICTLY FORBIDDEN and will be rejected in review.

### 22.1 Retention Hooks

| Hook | Mechanism | Target Metric |
|---|---|---|
| Daily Habit | [Trigger + Variable Reward mechanism. Ref: Section 5.5 Behavioral Patterns] | D7 retention > X% |
| Progress Tracking | [Visible progress indicator — quantified progress reflecting real user achievement] | Weekly active > X% |
| [Add hook] | | |

### 22.2 Push Notification Strategy

| Type | Timing | Personalization |
|---|---|---|
| Onboarding (Day 1) | T+23h if FVM not completed | User name + specific incomplete step |
| Feature Discovery | Day 3 if the feature hasn't been used yet | Feature name + value prop |
| Re-engagement | D7 if not returned | [Personalized progress / social trigger / time-sensitive] |
| [Add type] | | |

## Section 23 — RELEASE PLANNING & ROADMAP

> Purpose: Connect the product spec to the real development schedule. MUST have contingency scenarios for every critical milestone.

### 23.1 Milestones (10 Phases)

| Ph | Phase Name | Target Date | Exit Criteria / Quality Gate |
|---|---|---|---|
| 0 | Discovery & Research | [Date] | User research complete. JTBD validated. Competitive analysis done. |
| 1 | Requirements Lock | [Date] | Gates G-01+G-02+G-03 GREEN. Figma designs reviewed. |
| 2 | Architecture Design | [Date] | Gates G-04+G-05 GREEN. Domain model + Data model finalized. |
| 3 | Core Infrastructure | [Date] | Gate G-06 GREEN. Auth flow, networking, SwiftData stack running. |
| 4 | P0 Features | [Date] | Gates G-07+G-08+G-09 GREEN. All P0 ACs passing. |
| 5 | P1 Features | [Date] | Gate G-10 GREEN. P1 features code-complete. |
| 6 | Native Integration | [Date] | Gate G-11 GREEN. Deep links, push, Spotlight on a physical device. |
| 7 | Accessibility & Polish | [Date] | Gate G-12 GREEN. Accessibility audit passed. UI polish complete. |
| 8 | Analytics & Beta | [Date] | Gate G-13 GREEN. TestFlight beta to [N] testers. Crash rate < 0.1%. |
| 9 | App Store Submission | [Date] | All 14 Gates GREEN. App Store assets complete. Review submitted. |
| 10 | Launch & Monitor | [Date] | Live on the App Store. Dashboard monitoring active. Hotfix plan ready. |

### 23.2 MVP Definition

| MVP Field | Content |
|---|---|
| MVP Hypothesis | "If we ship [features], [user archetype] will [behavior change] leading to [business outcome]." |
| Must Have (P0) | [3–5 features required for the app to have core value] |
| Should Have (P1) | [3–5 features that make the app better, ship if capacity allows] |
| Won't Have (V1) | [Explicit list: excluded features, with a clear reason — see Section 7.3] |
| MVP Success Signal | [Measurable metric after 2 weeks live: e.g. D7 > 30%, 100 daily active users, NPS > 40] |

### 23.3 Product Roadmap

> ★ NEW v6.0 IMPROVEMENT: Added a Contingency row — if Phase N is delayed, what is the scope cut and fallback plan.

| Phase | Timeline | Features / Objectives |
|---|---|---|
| Phase 1 / MVP | [Q? 20??] | [P0 features] — Core value loop complete. First cohort of real users. |
| Phase 2 / Growth | [Q? 20??] | [P1 features + user feedback fixes] — Viral loop or retention mechanics. |
| Phase 3 / Monetize | [Q? 20??] | [Subscription / IAP / Premium features] — Revenue model validated. |
| Phase 4 / Scale | [Q? 20??] | [Advanced features / Platform expansion / iPad / Mac Catalyst] |
| ⚠️ Contingency | [If Phase 1 delayed > 2 weeks] | Scope cut: Remove [Feature X, Y]. MVP = [reduced set]. Fallback: [TestFlight limited release] to [N] users. PO triggers this rule if the GA date slips. |

### 23.4 App Store Requirements

| Asset | Specification |
|---|---|
| App Name | [≤30 characters. Keyword research done? Primary keyword in name?] |
| Subtitle | [≤30 characters. Second keyword slot. Complements name.] |
| Description (Short) | [First 3 lines = most important (visible before "More"). Hook in line 1.] |
| Keywords (100 chars) | [Comma-separated, no spaces. No duplicate keywords from name/subtitle.] |
| Category (Primary) | [Category + Subcategory. Research competition category placement.] |
| Age Rating | [4+ / 9+ / 12+ / 17+] — do NOT default to 4+ without reviewing content |
| Privacy Policy URL | [URL required — must be live before submit] |
| Support URL | [URL + support email — must be live] |

> ★ NEW v6.0 IMPROVEMENT: Screenshot Copywriting Guidelines — based on App Store Optimization best practices.

| Screenshot | Copy Formula / Headline (≤28 chars) | Sub-copy (≤40 chars) | Scene / Feature Shown |
|---|---|---|---|
| SS-01 / "Hero" | [Primary benefit — action verb first. "Save 2 hours every week"] | [Specific how. "Auto-organizes your tasks by priority"] | [Most impressive visual state of the core feature] |
| SS-02 | [Secondary benefit or proof point] | [Supporting detail] | [Feature 2 showcase] |
| SS-03 | [Social proof / award / user quote] | ["Join 10,000+ users" or a stat] | [Usage/engagement visual] |
| SS-04 | [CTA / Value summary] | ["Free to start"] | [Pricing/signup screen] |

> Localize screenshots for each language. Hero shot (SS-01) = highest ROI for conversion optimization.

| Device Sizes Required | Resolution / Export Settings |
|---|---|
| iPhone 6.9" (required) | 1320 × 2868px @ 460ppi — iPhone 16 Pro Max |
| iPhone 6.5" (required) | 1284 × 2778px @ 460ppi — iPhone 14 Plus |
| iPad 13" Pro (if universal) | 2064 × 2752px @ 264ppi |

## Section 24 — RISKS, DEPENDENCIES & ASSUMPTIONS

> Gate G-05: Every risk MUST have a concrete mitigation. "We'll deal with it later" = Gate FAIL. Risk Score = Likelihood × Impact (1–5 scale).

### 24.1 Risk Register

| Risk ID | Category | Risk Description | L×I | Score | Concrete Mitigation (Owner, Date) |
|---|---|---|---|---|---|
| RK-01 | Technical | SwiftData CloudKit sync conflict rate rises sharply when > 500 concurrent edits | 4×3 | 12 | Implement conflict resolution UI (Section 9.4 ERR-SYN-001). Load test before Phase 6. Owner: Tech Lead |
| RK-02 | Technical | iOS 18 breaking change in SwiftData migration | 3×4 | 12 | Track Apple release notes weekly. Migration test suite. Contingency: freeze SwiftData version. Owner: Dev Lead |
| RK-03 | Deadline | Phase 4 P0 features exceed estimate by > 30% | 3×5 | 15 | Sprint velocity tracking from Phase 3. Contingency scope-cut plan in Section 23.3. Owner: PO |
| RK-04 | App Store | Rejection due to missing Privacy Manifest entry | 2×5 | 10 | Privacy Manifest checklist in Section 20.4 completed before submit. TestFlight review first. Owner: PO + Dev |
| RK-05 | App Store | Screenshot/description rejection due to policy violation | 2×3 | 6 | Review App Store Review Guidelines 2.3, 5.1 before creating assets. Owner: PO |
| RK-06 | Security | Keychain data not cleared on uninstall (shared group) | 2×4 | 8 | Unit test: install → uninstall → reinstall → verify clean state. Owner: Security Lead |
| RK-07 | Business | Competitor ships a similar feature within the V1 timeline | 3×3 | 9 | Accelerate First Value Moment (FVM) delivery. Differentiate on quality, not features. Owner: PO |
| RK-08 | Team | Key developer departure mid-project | 2×5 | 10 | Doc-first culture: every architectural decision must have written rationale in the PRD. Owner: PM |

> Risk Score: ≥15 = 🔴 Critical │ 10–14 = 🟡 High │ 6–9 = 🟠 Medium │ 1–5 = 🟢 Low

### 24.2 Dependencies

| Dependency | Type | Owner / Team | Risk if Delayed |
|---|---|---|---|
| [Backend API: /api/v1/[endpoint]] | External API | Backend Team | Phase 4 P0 blocked. Fallback: mock API in FeatureFlags |
| [Design System Figma — components frozen] | Design | Design Lead | UI development blocked. Gate G-08 cannot pass |
| [Third-party SDK: e.g., Payment / Analytics] | 3rd Party | [Vendor] | Revenue feature blocked. Evaluate alternative SDK |
| [Add dependency] | [Add dependency] | [Add dependency] | [Add dependency] |

### 24.3 Assumptions & Constraints

| Category | Assumption / Constraint |
|---|---|
| Business Assumption | [Market/user assumption that must hold true for the product to succeed] |
| Technical Assumption | [e.g. Backend API available and stable ≥ 99.5% uptime in Phase 4+] |
| Team Constraint | [Number of devs, fixed timeline, or any capacity constraint] |
| Budget Constraint | [Budget ceiling, APNS/Firebase costs, App Store fee consideration] |
| Regulatory Constraint | [GDPR / PDPA compliance required if the user base includes EU/Thailand] |

## Section 25 — CROSS-VALIDATION MATRIX

> Gate G-04: Every Domain Rule must have ≥1 Data Model field + ≥1 Feature AC + ≥1 AppError case. Any empty cell = Gate FAIL. MUST be 100% before Phase 3.

> ⚠️ This matrix is an ENFORCEMENT TOOL, not a formality. Empty cell = implementation gap. Fill before coding.

| Domain Rule | Data Model Field | Feature AC | AppError Case | Status |
|---|---|---|---|---|
| R-[X.Y.Z] [Rule Name] | [EntityName.fieldName] | [E0X-F0Y AC#] | [AppError.case] | ✅ / 🔄 / ❌ |
| [Rule 2] | | | | 🔄 |
| [Add rule] | [Add rule] | [Add rule] | [Add rule] | [Add rule] |

### 25.2 Open Questions Log

> Every unresolved question MUST have an owner and a deadline. A question past its deadline → escalate to the PO immediately.

| Q-ID | Question | Owner | Deadline | Resolution |
|---|---|---|---|---|
| Q-001 | [Unanswered question — clearly note which feature it affects] | [Name] | [Date] | 🔄 Open |
| Q-002 | [Add question] | | | |

## Section 26 — APPENDIX

### 26.1 Glossary

> ★ NEW v6.0 IMPROVEMENT: Added 8 new technical terms — MVVM, Repository Pattern, Actor Isolation, ViewState, AppMotion, AppDependencies, Privacy Manifest, ASO.

| Term | Definition |
|---|---|
| MVVM | Model-View-ViewModel: an architecture pattern separating UI (View) from business logic (ViewModel) and data (Model). ViewModel does not import SwiftUI. |
| Clean Architecture | A 4-layer architecture: Domain / Data / Feature / UI. Each layer only depends on the layer inside it. No UIKit/SwiftUI import in Domain. |
| Repository Pattern | An abstraction layer between Domain and the data source. ViewModel calls a Protocol; the implementation can be swapped (SwiftData, API, mock). |
| Protocol-Oriented Programming | A Swift paradigm favoring protocol + extension over class inheritance. Enables mock injection and compile-time safety. |
| Actor Isolation (Swift) | A Swift Concurrency primitive. @MainActor ensures ViewModel updates run on the main thread. Actor type for data-race-free shared state. |
| ViewState<T> | A generic enum: .idle \| .loading \| .loaded(T) \| .empty \| .error(AppError). Mandatory exhaustive switch — no implicit nil state. |
| AppRoute | A type-safe navigation enum. Every NavigationStack destination is an enum case with associated values. String-based routing is forbidden. |
| AppDependencies | An @Observable class containing all injected services. Injected via @Environment. NOT a singleton. Enables mock replacement in tests. |
| AppMotion | A namespace for animation constants. Generated from PRD Section 14. Do NOT define animations inline in Views. |
| AppError | A typed error enum implementing LocalizedError. Every throw in the app MUST be an AppError case — no naked Error. |
| SwiftData | Apple's native ORM framework (iOS 17+). @Model macro creates a persistent class. #Predicate type-safe query. Replaces Core Data. |
| JTBD | Jobs-to-be-Done: a framework for analyzing user motivation. "When [context], I want to [goal] so I can [outcome]" — not focused on demographics. |
| North Star Metric | A single metric reflecting core value creation. User-outcome based, not a vanity metric (DAU/MAU are not specific enough). |
| OKR | Objectives & Key Results: a goal-setting framework. Objective = qualitative, inspiring. Key Results = quantitative, measurable, time-bound. |
| FVM | First Value Moment: the first moment a user receives core value from the app. Target: within N steps from install. Tied to onboarding design. |
| TAM/SAM/SOM | Total/Serviceable/Serviceable Obtainable Market. Used for market sizing in Section 6. SOM = realistic target within 18 months. |
| Gate | Quality Gate: a mandatory checkpoint that must pass before moving to the next phase. 14 gates in this PRD. "Ship and fix later" = a Gate violation. |
| Deep Link | A URL scheme (appname://path) mapping to an AppRoute case. Must work on a cold app launch. Test on a physical device. |
| Privacy Manifest | PrivacyInfo.xcprivacy: a required file (iOS 17+) declaring all API categories and data types collected. Missing = App Store rejection. |
| OWASP MASVS | Mobile Application Security Verification Standard. Level 1 = baseline for every app. Level 2 = sensitive data apps. Ref: Section 20.2. |
| WCAG AA | Web Content Accessibility Guidelines Level AA. Contrast ratio ≥ 4.5:1 for body text — the **floor**. This PRD specifies ≥ 5.0:1 (★ v6.4) because Apple's runtime audit rejects pairs that only just clear the floor. |
| HIG | Human Interface Guidelines: Apple's design standard. Must be followed to pass App Store review. Section 15.2 checklist. |
| Skeleton View | A loading placeholder animation (shimmer effect). MUST replace the ProgressView spinner for content loading. Rule H-07. |
| ASO | App Store Optimization: optimizing title/subtitle/keywords/screenshots to increase search ranking and conversion rate. |
| A/B Test | A controlled experiment: splitting users into control and treatment groups. Hypothesis-driven. Results measured via AnalyticsEvent. Ref: Section 21.3. |

### 26.2 References

| # | Resource | URL / Location |
|---|---|---|
| 1 | Apple Human Interface Guidelines | https://developer.apple.com/design/human-interface-guidelines |
| 2 | SwiftData Documentation | https://developer.apple.com/documentation/swiftdata |
| 3 | Swift Concurrency (Actors) | https://docs.swift.org/swift-book/LanguageGuide/Concurrency.html |
| 4 | App Store Review Guidelines | https://developer.apple.com/app-store/review/guidelines |
| 5 | Privacy Manifest (PrivacyInfo.xcprivacy) | https://developer.apple.com/documentation/bundleresources/privacy_manifest_files |
| 6 | OWASP Mobile Security Testing Guide | https://mas.owasp.org/MASTG |
| 7 | WCAG 2.1 AA Guidelines | https://www.w3.org/TR/WCAG21 |
| 8 | Apple Accessibility (iOS VoiceOver) | https://developer.apple.com/accessibility/ios |
| 9 | Swift Testing Framework | https://developer.apple.com/xcode/swift-testing |
| 10 | Xcode Organizer & Instruments | https://developer.apple.com/documentation/xcode/improving-your-app-s-performance |
| 11 | iOS Claude Code Framework v26.7 (consumes this PRD) | https://code.claude.com/docs |
| 12 | App Store Connect — Analytics | https://appstoreconnect.apple.com |

---

*iOS PRD Ultimate v6.4 · English Edition · Translated from the original Vietnamese-primary bilingual template*
*Senior PO Edition · 27 Sections, 0 → 26 (incl. 0.5 Premium Aesthetic Direction) · 14 PRD Quality Gates (G-01 → G-14, v6.4)*

> **v6.3.1 patch:** Section 0.4 (Project Configuration) was physically printed AFTER
> Section 0.5 in v6.3 — a leftover from inserting 0.5 without moving 0.4. Reordered
> to 0.1 → 0.2 → 0.3 → 0.4 → 0.5 to match the numbering. No content changed, no
> gates renumbered.
