/**
* Name: bdi-hierarchy-reworked, version 2.36
* Author: Dario Dubberstein, Friedrich Schiller University Jena
* Description: BDI agent-based model of the diffusion of post-quantum-safe (PQS) encryption among
*       large organisations (enterprise, enterprise_medium) and SMEs (business_small, startup_it).
* Tags: bdi, innovation diffusion, post-quantum cryptography, sme, probabilistic decision making
* Written for GAMA 2025.6.4. Needs ../includes/100-Points/entities.shp and ../includes/Icons/.
*
* ===================================================================================
* OVERVIEW OF THE CURRENT VERSION (v2.36)
* ===================================================================================
* Each organisation passes an inertia phase, then repeatedly draws one of three intentions (adopt,
* improve, idle) with weights from its desire to adopt. Its knowledge, resources, funds and cost
* change over time, and adopters raise the market pressure on all others through a fixed network.
* One cycle can be read as about one month. A run ends when all organisations have adopted (status 8), at the latest
* at cycle max_cycle_safety_cap.
*
* Equation numbers: comments use the numbers of the concept paper (Schindler & Dubberstein 2023).
* The article on this version numbers them differently:
*       Eq.33 inertia = Eq. 1        Eq.34 resources (in_res) = Eq. 2     Eq.35 funds = Eq. 3
*       affordability (prob_cost) = Eq. 4   Eq.38 desire to adopt = Eq. 5   Eq.7 market pressure = Eq. 6
*
* Main parameters and their defaults:
*       world_seed (0 = off)          starting population; run seed = world_seed x 1000 + run index + 1
*       capacity_spread (0.0)         size-dependent starting capacity s (0 = equal for all types)
*       gov_budget_per_org (0.0), gov_target ("none")   support budget b and its recipients
*       desire_adopt_constant (3.0)   constant C of the desire function (subtracted)
*       randomize_starting_inertia, differentiate_inertia_by_type, starting_inertia_large/_sme
*       scenario_topdown, scenario_bottomup   seeding of eager large or small organisations
*
* Experiments:
*       Agent_Model, Policy_Comparison   GUI experiments for looking at single runs
*       V236_* (203)       all batch experiments behind the article, one plan file each, started with
*                          run_v236.bat [main|ext|sens|cap|lhs]; output in Results/2_36_*
*       Scenario_*, Diag_* (117)   earlier experiments (v1.0 to v2.29), kept for the record. They have
*                          no fixed starting population and are not used in the article. Started in this
*                          version they run with the v2.36 dynamics and do not reproduce old results.
*
* The version log below is chronological. Entries describe the state at the time; several findings of
* early versions were revised later (see v2.28 to v2.31 on runs that cluster by launch, v2.34 on the
* resource update and v2.36 on the network weights).
*
* ===================================================================================
* VERSION LOG (reworked branch)
* ===================================================================================
* v1.0  Performance rework: dedup'd placement logic, deferred CSV writes to end_simulation,
*       replaced fake "50 sims in one GUI experiment" with real `type: batch` experiments,
*       added Scenarios 1-5 scaffolds (random baseline, improved runs, government, top-down,
*       bottom-up).
* v1.1  Formula audit against paper equations 1/7/33/34/35/38 (extracted from the docx's
*       embedded OMML equation objects). Fixed: market species copy-paste bug (adopt_status
*       _startup_it was never updated); inert_pressure had no default (silently 0.0); base
*       org species had self-referential init formulas (in_know/in_res/cost read their own
*       uninitialised 0.0). Restored independently-weighted desire_adopt (Eq.38) and inertia
*       (Eq.33) -- previously collapsed into one shared "pressure" term, which made gov_fin/
*       gov_leg impossible to tune separately from everything else. Added missing fin_matching
*       (Eq.35). Scenario 3 (government) reworked to use these real weights instead of a
*       crude multiplier.
* v1.2  organisations is now DERIVED from nb_enterprise+nb_enterprise_medium+nb_business_small
*       +nb_startup_it (via base_nb_* x agent_count_scale) -- base `org` species can no longer
*       be accidentally instantiated; removed the dead org-tracking perceive blocks in market.
*       Fixed a regression from v1.1: the link reflex had been gated entirely behind
*       enable_link_visualization, which would have silently broken pre_mar in batch mode
*       (degree_of_market_pressure never grows without it). Split into compute_social_pressure
*       (always runs; O(n) via per-agent counted_links list, not a global rescan) and gated
*       visual-only agent creation. pre_mar's outdegree-weighted design flagged as an intended
*       contribution beyond the paper's Eq.7 -- to be written into the paper after the analysis
*       phase, not changed in code.
* v1.3  Version header added. Nested-ternary expressions in compute_social_pressure replaced
*       with explicit if/else (parser-safety, not a behaviour change). Added Scenario 6
*       (desire-weight sensitivity screen) and Scenario 7 (government x top-down / bottom-up
*       interaction).
* v1.4  Right-sized the entire batch suite for a single home PC (previously several experiments
*       had unintentional full-factorial blowups -- e.g. Scenario 3 was 5x4x4x100repeats=8,000
*       sims, Scenario 6 combined was ~98,000 combinations x50). Split Scenario 6 into nine
*       separate single-factor experiments (6A-6I), one per desire_adopt weight, true OFAT.
*       Fixed a latent bug affecting every batch experiment: "Agent count scale" was declared
*       with min/max instead of init, so GAMA would have swept it as an extra factor in every
*       scenario (silently 4x-ing every combination count) rather than holding population fixed.
*       Suite-wide total is now ~1,860 simulations (210-cycle cap each): S1=100, S2=270, S3=360,
*       S4=150, S5=120, S6(A-I)=540, S7=320. Run order suggestion: S1 first (establishes the
*       baseline + sanity-checks the model runs correctly at all), then S6A-6I (cheap, tells you
*       which weights matter before spending time on S2/S3), then S2-S5, then S7 last (needs
*       S3/S4/S5 findings to interpret meaningfully).
* v1.5  Fixed two real errors surfaced by actually opening this in GAMA:
*       (1) `get_liking(tempDestination)` isn't a valid operator -- `liking` is an attribute of
*       the social_link object, so this is now `tempDestination.liking` directly.
*       (2) `save simulations to: X type: "csv" attributes: [...]` used an invalid `type:` facet
*       and ran every cycle with no `when:` guard (same per-cycle I/O problem fixed elsewhere in
*       v1.0, re-introduced here). Replaced across all 16 experiments with a single shared
*       `log_trajectory` reflex in `global` (runs automatically for every simulation, batch or
*       GUI, without needing to be duplicated per-experiment) using the correct `format:`/
*       `header:` facets, a race-safe header write (`int(self) = 0` picks exactly one replicate
*       to write the header instead of a `file_exists()` check multiple concurrent replicates
*       could race on), and periodic (every trajectory_log_interval=5 cycles) rather than
*       per-cycle logging. Every scenario now writes the SAME column schema to its own
*       trajectory_output_path, making cross-scenario analysis a plain CSV join/concat instead
*       of reconciling 16 different schemas.
* v1.6  Fixed a genuine pre-existing bug in the ORIGINAL model (confirmed present, unmodified, in
*       the source upload): `do add_desire(overcome_inertia);` never specified `strength:`, which
*       GAMA defaults to 0.0. At cycle 0 this is the only desire an agent holds, so the BDI
*       engine's weighted random tie-break among "highest priority" mental states was choosing
*       from a single 0.0-weighted option, throwing "Distribution elements should not be all
*       equal to 0" (Random.opRndChoice, via selectMentalStateWithHighestPriority). Every other
*       add_desire call in the model already specified strength explicitly -- this was the one
*       exception. Fixed with strength: 1.0. Only surfaced now because a real batch of hundreds
*       of seeds finally hit the unlucky tie-break path the old fake "batch" never exercised.
* v1.7  The v1.6 fix did NOT resolve the crash (confirmed by the author re-running) -- meaning the actual
*       trigger is something other than overcome_inertia's own priority. Traced every add_desire
*       call in the model: the two other candidate trios (adopt/check_improvements/idle in
*       check_inertia AND idling; improve_know/improve_man/improve_emp in improve_odds) can be
*       shown mathematically not to hit "all zero" under normal float values -- so the real cause
*       isn't confidently identifiable from reading the code alone. Added TEMP DIAGNOSTIC write
*       statements at all three sites (check_inertia, idling, improve_odds) that fire whenever any
*       of the relevant values lands exactly on 0.0 or 1.0, printing every upstream term that fed
*       it. These are safe, no-op unless triggered, and should be removed once the real cause is
*       confirmed from the console log. NEXT STEP: re-run and paste back any "DEBUG ..." lines
*       that appear in the console right before the crash.
* v1.8  The author confirmed v1.7's diagnostics produced NO console output despite the crash still
*       occurring -- meaning the =0.0/=1.0 filter in each diagnostic was itself the problem (a NaN
*       fails every equality check including that filter, so a NaN pathway would silently produce
*       no output, matching what was observed). Broadened all three diagnostics to unconditional
*       cycle-0 logging instead of a guessed trigger condition. Added a diagnostic to
*       compute_social_pressure printing each org's social_link_base length at cycle 0 (checking
*       whether perceive/socialize has populated it yet by the time this reflex runs, an
*       execution-order question raised while investigating whether the social-link rework
*       (get_liking -> tempDestination.liking) is implicated). Added a diagnostic confirming the
*       overcome_inertia add_desire call itself fires. Investigated a lead on `com`'s formula
*       (org.liking/dominance/solidarity/familiarity/trust) -- on inspection this is NOT broken,
*       it's the org's own attribute, unrelated to social_link's .liking; ruled out, not fixed.
*       ALSO fixed the batch CSV header bug (confirmed via the author's screenshots: header present in
*       gui_run.csv, completely absent in scenario1_random_baseline.csv) -- int(self)=0 does not
*       reliably identify "the first" batch replicate. Replaced with an unconditionally-correct
*       rule: every simulation writes its own header at cycle=0, accepting harmless duplicate
*       header rows in combined batch CSVs (trivial to filter when read for analysis).
* v1.9  ROOT CAUSE FOUND, confirmed by reading GAMA's actual SimpleBdiArchitecture.java source
*       (cloned from github.com/gama-platform/gama) rather than guessing further. Every cycle,
*       executePlans calls selectObligationWithHighestPriority BEFORE selectDesireWithHighestPriority.
*       When probabilistic_choice is true (as this model had it, org.probabilistic_choice <- true),
*       that method builds its candidate list by matching current mental states against DECLARED
*       NORMS ONLY -- and this model declares zero norms anywhere. The candidate list is therefore
*       always empty, yet the engine unconditionally feeds it to Random.opRndChoice, which throws
*       "Distribution elements should not be all equal to 0" on empty input in the GAMA build this
*       project targets (the current dev-branch source handles this gracefully instead -- a
*       version-specific engine edge case, not a mistake in this model's own formulas). This also
*       explains "2 of 30 agents": the exception halts the simulation step the instant it fires,
*       so only the first agent(s) GAMA happens to process before the crash get reported -- every
*       agent was equally exposed, confirmed by it crashing in Simulation 0 of a single GUI run,
*       not just deep into a batch. Fixed: org.probabilistic_choice <- false. Tradeoff, flagged
*       for the record: this changes improve_odds' selection among improve_know/improve_man/
*       improve_emp from a WEIGHTED-RANDOM pick (proportional to probability_in_know/probability_man/
*       probability_emp) to a DETERMINISTIC pick of whichever is currently weakest -- still
*       defensible, just different from the original intent. All TEMP DIAGNOSTIC write statements
*       (v1.7/v1.8) are left in for ONE more verification run to confirm this actually resolves
*       the crash before they get stripped out -- given two earlier fixes in this log turned out
*       incomplete, confirming before cleaning up felt safer than assuming this one is different.
* v2.0  The author wants to KEEP probabilistic (weighted-random) decision-making for realism -- turning
*       it off entirely wasn't acceptable. probabilistic_choice must still stay false (it's read
*       by the engine for the crash-prone obligation-selection path regardless of how desires get
*       added), but the stochastic behaviour it used to provide is now implemented EXPLICITLY via
*       GAML's own rnd_choice() operator in check_inertia, idling, and improve_odds -- each now
*       picks exactly ONE of its candidate desires with probability proportional to its weight
*       (desire_adopt / probability_in_know / etc.), computed and visible directly in the plan
*       body rather than delegated to the engine's internal mechanism. This fully preserves the
*       weighted-random human-behaviour-reflecting intent while remaining completely independent
*       of the norms/obligations code path that caused the crash -- arguably a better fit for a
*       paper's methods section too, since the exact probability formula used at each decision
*       point is now explicit in the model rather than implicit in architecture internals.
*       Removed all TEMP DIAGNOSTIC write statements now that the root cause is confirmed and
*       fixed both structurally (probabilistic_choice false) and behaviourally (rnd_choice).
* v2.1  v2.0 progressed the crash from cycle 0 to cycle 1 -- confirmed genuine progress, not a
*       new bug -- then hit a NEW, more specific and directly diagnosable error: "Distribution
*       elements should be positive" (rnd_choice requires strictly positive weights, not just
*       non-zero), with improve_know=-0.4559... in the actual runtime log. Root cause: in_know's
*       own declaration comment says it's designed to grow via improve_know ("later combined with
*       human knowledge") -- once an agent's in_know grows past 1.0 from an earlier successful
*       improvement, `probability_in_know <- 1 - in_know` goes negative. Not a rare edge case:
*       it's the predictable, eventual result of the model's own intended growth dynamics, so it
*       needed a floor rather than a one-off patch. Fixed with max(0.01, 1-x) on all three
*       improve_odds weights. Also proactively added a smaller floor (max(0.001, ...)) to the
*       check_inertia/idling desire_adopt trio -- desire_adopt is mathematically always strictly
*       in (0,1) as a sigmoid output, so it shouldn't need this, but given improve_odds' identical
*       "shouldn't go negative" assumption just broke in practice from float saturation over many
*       cycles, added the same safety margin rather than assuming this one is safe by construction.
* v2.2  Model runs clean end-to-end -- confirmed by the author, first real batch results in hand
*       (scenario1_random_baseline.csv, scenario2_improved_runs.csv). Analysis of that data found
*       a real parameter-sweep bug, unrelated to the crash-fixing work above: Scenario 2's two
*       `min:/max:/step:` batch parameters did not produce the intended [0.5, 1.0, 1.5] levels --
*       override_d_prob_cost was stuck at exactly 1.0 in every row, and override_d_in_know showed
*       [1.0, 1.5, 2.0] (shifted up one step, with 2.0 outside the declared max: 1.5 entirely).
*       Suspicious pattern: both anomalies center on 1.0, which is each variable's own GLOBAL
*       declared default -- suggests min:/max:/step: batch parameters interact badly with a
*       variable's existing default when no explicit init: is given, though this couldn't be
*       confirmed without a GAMA install to test against. Rather than chase the exact mechanism,
*       converted every remaining min:/max:/step: batch parameter (Scenario 2, Scenario 4's
*       nb_topdown_hubs, and all of Scenario 6A-6I) to explicit among: [...] lists instead --
*       matches GAMA's own documentation examples for discrete parameter levels, and is
*       unambiguous regardless of the min/max/step root cause. NOT yet re-verified against a real
*       run (no new batch results in hand since this change) -- next run should confirm the
*       correct 9-combo/3-combo/etc. coverage actually appears.
* v2.3  The author confirmed Scenario 1/2 runs went to FULL completion, not interrupted early -- this
*       overturns the v2.2-era assumption that low-adoption "stalled" rows were just an
*       interrupted batch. They are NOT: ~15-18% of simulations in both scenarios (12/65 in S1,
*       13/81 in S2) have a last-logged row at a cycle that is neither a completion point
*       (finished_adopting = organisations) nor the hard cap (cycle = 210, as it was at the time)
*       -- e.g. stopping at
*       cycle=75 with 29/30 adopted. Every stop point lands exactly on a trajectory_log_interval
*       boundary (multiple of 5), consistent with an individual simulation silently erroring out
*       between one log write and the next, rather than a genuine model stall (nothing in the
*       until: condition should let a replicate halt at an arbitrary intermediate cycle on its
*       own). Root cause NOT YET FOUND -- batch mode may not surface per-replicate errors as
*       visibly as the GUI's blocking dialog did for the earlier crashes, so this needs the
*       console/error log from that specific run to diagnose further.
*       Also added: model_version as both a filename prefix (every trajectory_output_path is now
*       model_version + "_<name>.csv") and an actual logged CSV column, so results always
*       self-document which model version produced them even if a file gets renamed or several
*       versions' outputs get concatenated later.
* v2.4  ROOT CAUSE of v2.3's mystery found: the author spotted it directly from GAMA's batch progress
*       panel -- individual replicates were at wildly different cycle counts (168-211) while the
*       whole group was clearly being managed together, and hypothesized that one replicate hitting
*       the 210 cap was killing the whole batch, cutting off slower siblings mid-run. Confirmed the
*       likely mechanism: the model's `end_simulation` reflex called `do pause;` at cycle=210 --
*       a GUI-scoped control statement that pauses GAMA's EXPERIMENT scheduler, not just the
*       individual simulation calling it. In a batch with many replicates under one experiment,
*       this would pause everything the instant any single replicate reached the cap, exactly
*       matching the observed truncation pattern. This was independently corroborated via a second
*       debugging trail on an unrelated GAMA project (found by the author) that hit the identical
*       symptom and root cause. Fixed: removed `do pause;` entirely -- per that same second
*       source's hard-won conclusion, a batch replicate shouldn't call anything to stop itself
*       (no pause, no die); `until:` is meant to be the sole authority and any model-side
*       termination action interferes with the scheduler.
*       Also replaced the hardcoded 210 cap itself with max_cycle_safety_cap (default 5000) across
*       every `until:` clause and the end_simulation reflex -- per the author's own point, 210 was
*       never a real modeling constant, just a leftover workaround from the old broken batch setup.
*       Since `funds` grows unboundedly each cycle, every simulation should converge to full
*       adoption on its own given enough cycles; the new cap is a runaway-guard, not a functional
*       limit.
*       Also corrected the CSV header mechanism (same second source): the v2.3 approach
*       (header: (int(self)=0) with rewrite: false unconditionally) never had anything actually
*       CREATE the file, which likely explains why it silently produced no header at all. Replaced
*       with the validated pattern: rewrite: and header: both tied to the SAME condition
*       (int(self)=0 AND cycle=0) -- exactly one simulation does the real create/overwrite, on its
*       own very first log event only (not every subsequent write, which would wipe out
*       everything accumulated since); every other write from every replicate strictly appends.
*       NOT YET RE-VERIFIED against a real run -- next run should confirm both the header now
*       appears exactly once and that no batch gets truncated early by a sibling hitting the cap.
* v2.5  First real batch results in hand for v2.4 (100 replicates, scenario1_random_baseline.csv).
*       GOOD NEWS: the do pause; fix worked -- all 100/100 replicates present (was 65/100 pre-fix),
*       confirming the batch-scheduler-halting bug is resolved. 99/100 reached full adoption.
*       BAD NEWS: the v2.4 header fix (int(self)=0 tied to both rewrite:/header:) was checked
*       against this real run and failed completely -- ZERO header rows anywhere in the file.
*       int(self) apparently never evaluates to 0 for any replicate in this project's specific
*       GAMA setup (a version/config difference from the second source this pattern came from).
*       This is the third distinct single-header mechanism tried and all three have failed
*       differently. Reverted to the one mechanism actually PROVEN to work empirically: every
*       simulation writes its own header unconditionally at cycle=0 (one duplicate header row per
*       replicate in the combined file, harmless and trivially filtered). Not chasing a fourth
*       clever automated approach -- correctness over elegance.
*       ALSO FIXED: a separate, real bug hit during this same testing round -- the `socialize
*       liking:` computation (perceive block, org species) threw an intermittent ClassCastException
*       ("Integer cannot be cast to IExpression") when constructing point(my_color.red, ...) from
*       rgb .red/.green/.blole int accessors combined with distance_to. Failed on one run, then
*       worked identically on an unchanged retry -- an engine-level casting quirk, not a logic
*       bug. Rewritten as plain Euclidean-distance arithmetic (same formula, same result),
*       avoiding point()/distance_to entirely for this purpose. The one stalled replicate in the
*       v2.4 data above (cycle=70, 29/30 adopted) is very likely this same bug hitting a single
*       agent mid-run -- should resolve on the next run under this fix.
*       SUBSTANTIVE FINDING from the v2.4 data, independent of any bug: median time-to-completion
*       across the 99 finishers is cycle 245 (range 60-415). The OLD cycle=210 cap (removed in
*       v2.4) was cutting off roughly HALF of all runs before they ever finished -- every earlier
*       result set produced under that cap (original Scenario 1/2 data) is systematically biased,
*       counting genuine eventual-converges as failures purely from an artificial cutoff. Worth
*       flagging clearly whenever those earlier runs get revisited or compared against new data.
* v2.6  Reviewed real Scenario 6A/6B/Scenario 3 results. Scenario 6 confirmed working correctly
*       (60/60 replicates each, clean 3-level among: coverage) -- gave a first real sensitivity
*       read: d_prob_cost weight 0.5/1.0/1.5 -> median completion 150/100/50 cycles; d_in_know
*       weight -> 177.5/105/60. Both cleanly monotonic, tight spread.
*       Scenario 3's combo coverage first looked doubled on a misread of the groupby output --
*       re-verified clean: exactly 12 combos x 30 replicates = 360, no duplication.
*       REAL FINDING, not yet resolved: Scenario 3's baseline combo (subsidy=0, govfin=1.0,
*       govleg=1.0 -- nominally identical to Scenario 1's baseline) shows a mean of ~1198 cycles
*       across all 30 replicates, tightly clustered (1150-1230), vs. Scenario 1's baseline showing
*       60-415 cycles with much higher variance for the SAME nominal parameters. Systematic
*       slowdown plus collapsed variance doesn't look like ordinary randomness. Leading
*       hypothesis: sum_outdegree/degree_of_market_pressure are declared in `global` scope, which
*       should mean each simulation gets its own independent copy -- but if GAMA's batch execution
*       isn't isolating that state cleanly across many concurrently-managed replicates (same
*       category of issue as the already-confirmed do pause; scheduler bug), a bigger batch
*       (Scenario 3's 360 sims vs Scenario 1's 100) would inflate degree_of_market_pressure with
*       contributions from OTHER simulations' agents, artificially suppressing pre_mar for
*       everyone uniformly. NOT YET CONFIRMED. Added Scenario_3_Diagnostic_SingleCombo -- same
*       baseline combo run alone (1 combo x repeat:30 = 30 sims, matching Scenario 1's scale) to
*       isolate batch size as the variable under test. DELETE this diagnostic experiment once the
*       question is resolved either way.
* v2.7  CONFIRMED via the diagnostic run: same baseline combo, isolated to 30 replicates, converged
*       in a median of 70 cycles (mean 68) -- not 1198. Three data points now perfectly monotonic
*       with batch size: 30 sims -> 68 mean, 100 sims (Scenario 1) -> ~150-245 median, 360 sims
*       (Scenario 3) -> 1198 mean. Confirms global state leaking across concurrently-running
*       simulations, scaling with how many run together -- the same category of issue as the
*       already-confirmed do pause; scheduler bug, just a second, independent instance of it.
*       Fixed: stopped incrementally accumulating degree_of_market_pressure (`+ 1` per new link)
*       and sum_outdegree (`+ outdegree` per adoption) as raw `global`-scope floats -- exactly the
*       vulnerable pattern if GAMA's batch execution isn't isolating that state as cleanly as
*       normal semantics promise. Both now RECOMPUTED FRESH every cycle as aggregates over the
*       current simulation's own agent population (new reflex: recompute_population_aggregates),
*       which is robust regardless of whether the incremental-global pattern leaks, since species
*       populations are basic simulation semantics, isolated per replicate far more fundamentally
*       than an arbitrarily-mutated global float.
*       ALSO fixed finished_adopting the same way, even though it wasn't directly implicated by
*       the pre_mar evidence -- it used the identical incremental-global pattern, and it's the
*       exact variable the until: stopping condition depends on, so it wasn't worth leaving as a
*       possible remaining risk given how central it is to every result gathered so far.
*       Removed Scenario_3_Diagnostic_SingleCombo now that its purpose is served.
*       NOT YET RE-VERIFIED against a real run -- next run of any multi-combo experiment should
*       confirm completion times no longer scale with batch size.
* v2.8  v2.7's fix did NOT resolve it -- re-ran the FULL Scenario 3 (all 12 combos), baseline
*       combo now showed mean 1318.67 (worse than v2.5/v2.6's 1198.33), same tight-cluster
*       signature. This means the three variables fixed in v2.7 (degree_of_market_pressure,
*       sum_outdegree, finished_adopting) were not the (sole) cause -- ruled out chasing more
*       individual global variables blindly and looked for a structural explanation instead.
*       FOUND: GAMA's `perceive` statement has an experimental `parallel:` facet that defaults to
*       true, automatically using multi-threaded concurrent execution once a perceive's target
*       list exceeds a default threshold of 20 agents (confirmed from GAMA's own documentation).
*       This model's default `organisations` is 30 -- above that threshold -- so every perceive
*       block here (there are 9: 8 in market's status-tracking, 1 in org's socialize block) has
*       been running with experimental concurrency enabled the whole time, with no explicit
*       opt-out anywhere in the original model. If the shared state perceive touches
*       (counted_links, social_link_base, the aggregates chased in v2.7) isn't fully thread-safe
*       under that concurrency, more simulations running at once means more total thread
*       contention system-wide -- which would explain the batch-size correlation independent of
*       which specific global variable was suspected. Added `parallel: false` to all 9 perceive
*       statements, forcing sequential execution. Also added `parallel: false` to the 4
*       large-population `ask enterprise+enterprise_medium+business_small+startup_it` init blocks
*       (Scenario 2/3/6 parameter overrides) for consistency, though these are one-time init calls
*       and less likely to be the dominant driver of a per-cycle-compounding slowdown than
*       perceive, which runs every cycle for every agent.
*       NOT YET RE-VERIFIED against a real run. This is the second attempt at this specific
*       symptom -- if this doesn't resolve it either, the next step should be checking whether
*       GAMA's own batch-level `parallel:` facet (controls whether replicates themselves run
*       concurrently, separate from perceive's own facet) is implicated instead.
* v2.9  Extensive investigation (outside this file, in GAMA's own application preferences) traced
*       the slowdown to a within-batch-run degradation that scales with total simulations per
*       launch -- confirmed via a near-perfect negative correlation between simulation creation
*       order and completion cycle WITHIN a single fixed-parameter combo (ruling out any genuine
*       parameter effect as the explanation). Tested GAMA's two "Parallelism" preferences
*       independently: disabling "In batch, allow to run simulations with all available
*       processors" alone gave the best result seen (Scenario 3 baseline: 1840 -> 136 cycles,
*       back in the expected range) -- but ALSO disabling "Allow experiments to run simulations in
*       parallel" (full sequential) made it WORSE again (baseline -> 705, correlation -> -0.999),
*       ruling out simulation-to-simulation thread contention as the mechanism and pointing at a
*       genuine within-run resource accumulation issue in the GAMA engine itself (same category as
*       the documented GitHub issue #291, "batch simulation duration increases over a run" --
*       reportedly fixed in 2025-06, the author confirmed running 2025.6.4, so this may be a related but
*       distinct recurrence). Not fixable from this file. RECOMMENDED GAMA PREFERENCE going
*       forward: "Allow experiments to run simulations in parallel" = Yes, "run simulations with
*       all available processors" = No -- empirically the best of the combinations tested.
*       PRACTICAL MITIGATION implemented here: since the degradation scales with simulations per
*       launch, split every experiment with more than ~150 total simulations into smaller chunks,
*       each launched separately, results concatenated afterward. Scenario 2 (9 combos, 270 sims)
*       -> Scenario_2A/B/C (3 combos x 90 sims each, split by override_d_prob_cost). Scenario 3
*       (12 combos, 360 sims) -> Scenario_3A/B/C (4 combos x 120 sims each, split by
*       gov_subsidy_amount) -- this is the experiment that surfaced the whole problem; any earlier
*       Scenario 3 result, including the "clean monotonic government effect" that looked
*       convincing before the degradation was found, should be treated as unreliable and
*       re-collected. Scenario 7 (16 combos, 320 sims) -> Scenario_7A/B/C/D (4 combos x 80 sims
*       each, split by the topdown/bottomup toggle pair).
*       ALSO doubled the default agent population: agent_count_scale default and every
*       experiment's override changed from 1 to 2 (30 -> 60 agents), per the author's request given
*       runs comfortably finished in ~10 minutes with headroom to spare.
* v2.10 v2.9's 3-chunk Scenario 2 (90 sims/chunk) was checked against real data and STILL showed
*       severe degradation (-0.90 to -0.93 correlation within every isolated parameter level) --
*       worse than Scenario 3's 120-sim chunks, which came back clean. Smaller total sims per
*       launch was not sufficient on its own; ruled out session-order too (Scenario 2 ran FIRST
*       in the session, freshest, yet showed the worse result). Root cause remains unresolved.
*       Rather than keep spending run time on more isolated diagnostics, stopped chasing the
*       mechanism further and matched every remaining multi-combo experiment to the ONE pattern
*       that has been clean in every check so far: fully single-combo per launch, nothing else
*       swept within the same run (matches the original 30-sim diagnostic and every one of
*       Scenario 6's chunks, none of which ever showed this). Scenario 2 -> 9 standalone
*       experiments (Scenario_2_ProbCost{X}_InKnow{Y}, repeat:30 = 30 sims each, both weights
*       fixed). Scenario 7 -> 16 standalone experiments (repeat:20 = 20 sims each, all four
*       parameters fixed) -- applied pre-emptively without separately re-testing the 4-chunk
*       version, since it has the same structural risk as Scenario 2's chunks did. More
*       experiments to launch individually, but each one should now be trustworthy data rather
*       than something that needs re-validating.
* v2.11 v2.10's fully-isolated single-combo Scenario 2 experiments were checked against real data
*       and STILL showed the same severe correlation (-0.90 to -0.93) as everything before them --
*       proving this is not about combo count, chunk size, or parameter count AT ALL. Checked all
*       9 Scenario 6 experiments too: every one of 27 within-level checks (9 experiments x 3
*       levels) landed in a strikingly narrow -0.82 to -0.87 band. This is a universal property of
*       how repeat:N batch replicates run on this GAMA installation, not something tied to any
*       experiment design choice made in this file. Confirmed the preference setting alone isn't
*       sufficient either -- held constant across a batch of runs that still showed wildly
*       inconsistent severity (Scenario 1 near -0.99, Scenario 4/5 only -0.19/-0.29). Root cause
*       remains unresolved and is very likely outside what's fixable from this file at all.
*       PIVOT: since restructuring hasn't eliminated the drift, stopped trying to eliminate it and
*       instead made it STATISTICALLY CORRECTABLE. First attempt at this (regressing cycle on
*       parameter level + creation order together, across a multi-level launch) was ALSO flawed --
*       parameter level and creation order are almost perfectly confounded when GAMA processes
*       swept levels as sequential blocks rather than interleaving them, so that regression cannot
*       separate the two effects; caught and discarded before being relied on.
*       The version that DOES work: within a launch that varies ONLY ONE thing (repeat:N of a
*       single fixed combo), position and parameter aren't confounded at all -- fit cycle ~
*       replicate_index within that launch, use the intercept as the drift-corrected estimate.
*       This only works if a launch truly has nothing else varying, so restructured Scenario 6
*       the same way Scenario 2/7 already were: 6A-6I's old 3-levels-per-launch design ->
*       27 fully standalone experiments (3 levels x 9 weights, repeat:20 = 20 sims each, one
*       weight fixed per launch, nothing else swept).
*       Added replicate_index (int(self), GAMA's own deterministic per-simulation index) as a
*       logged CSV column -- prior analysis was inferring position from file row order, a
*       reasonable proxy but not authoritative; this gives ground truth for the correction going
*       forward instead of an inferred stand-in.
* v2.12 Added S-curve diffusion milestone logging, per the author's request: standard checkpoints
*       at 5/10/20/35/50/60/75/80/90/95/97/99/100 percent of organisations adopted, not just the
*       single time-to-100% endpoint. Directly enables testing the holdout-bottleneck hypothesis
*       raised when strong government support came out SLOWER on time-to-100% despite the
*       mechanism (gov_fin/gov_leg drawn from rnd(-1,1), so amplifying the weight amplifies both
*       positive AND negative sentiment, and completion is bottlenecked by the most resistant
*       holdouts) suggesting it might speed up early/mid milestones while slowing the very end.
*       Implementation: thresholds computed as ceil(organisations * fraction) so they stay correct
*       if agent_count_scale changes; track_diffusion_milestones runs every cycle (not gated by
*       trajectory_log_interval like log_trajectory) so each crossing is captured at its exact
*       cycle, not rounded to the nearest 5-cycle log point; log_diffusion_milestones writes ONE
*       summary row per simulation, once, guarded by milestones_fully_logged, to an
*       automatically-derived path (trajectory_output_path with .csv swapped for
*       _milestones.csv) so none of the 58 existing experiment definitions needed touching.
* v2.12-ROOT-CAUSE  Analysis of the first full 58-experiment v2.12 dataset (real headless run)
*       finally exposed what the whole multi-turn drift investigation had actually been chasing:
*       comparing the SAME simulation's last periodic trajectory-log row against its own
*       cycle_100pct from the new milestone log showed e.g. cycle=370 (trajectory log) vs.
*       cycle=49 (milestone log) for the identical replicate. Full per-cycle trace confirmed it
*       directly: finished_adopting reached organisations (60/60) at cycle 50, then the
*       simulation kept running -- and log_trajectory kept dutifully logging identical "nothing
*       changed" rows -- all the way to cycle 370 where the log happened to end. The `until:`
*       condition was never actually being violated by the model; GAMA's batch engine just wasn't
*       promptly halting the simulation once it was satisfied, and simulations queued later in a
*       batch apparently accumulate more of this "zombie" post-completion runtime before GAMA
*       gets around to stopping them -- which is consistent with every symptom chased across the
*       v2.6-v2.11 investigation (the batch-size correlation, the creation-order correlation, the
*       inconsistency across GAMA parallelism preferences) without needing any actual leak, race
*       condition, or model-level bug to explain it. In hindsight, a large amount of that
*       investigation (the global-variable recompute fix, the perceive parallel:false fix, the
*       preference testing, the session-restart theory) was very likely chasing a measurement
*       artifact rather than anything wrong in the model's own logic -- worth being direct about,
*       since it cost real time. The milestone log (v2.12) is unaffected by this: its write-once
*       guard captures the exact cycle a condition first becomes true regardless of whatever the
*       simulation does afterward, so cycle_100pct (and the other checkpoints) are the trustworthy
*       source, not the trajectory log's tail. Confirmed clean across multiple experiments:
*       correlations dropped from -0.9/-0.99 (trajectory log) to 0.01-0.5 (milestone log), and
*       magnitudes dropped to a sensible ~35-90 cycles instead of 150-1800+.
*       Not fixed at the code level (no do die; or similar added) -- per the second source's
*       hard-won conclusion from earlier in this log, model-side termination actions seem to
*       interfere with the batch scheduler rather than help. Given the milestone log already
*       solves the correctness problem, the remaining "zombie time" is a wall-clock efficiency
*       cost, not a data-quality one -- worth revisiting only if run time becomes a bottleneck.
* v2.13 Added SME vs large-company diffusion milestone tracking, directly serving the paper's
*       stated goal (Schindler & Ruhland 2022, "The Threat of Quantum Computing to SMEs": SMEs
*       are less prepared for security threats than larger companies; the concept paper's own
*       framing flags them as vulnerable). Previously only the AGGREGATE finished_adopting was
*       tracked, so "do SMEs actually lag behind large companies in this model, and do the
*       intervention scenarios close or widen that gap" was never actually testable. Same
*       13-checkpoint design as v2.12's population-wide milestones, computed separately for
*       business_small+startup_it ("SME group") and enterprise+enterprise_medium ("large group"),
*       each against its own sub-population size. Writes a third summary file per simulation
*       (trajectory_output_path with .csv swapped for _group_milestones.csv), same write-once/
*       derived-path pattern as the population-wide milestone log. sme_finished_adopting and
*       large_finished_adopting use the same fresh-recompute-from-population pattern as v2.7's
*       finished_adopting fix, not incremental accumulation.
* v2.14 v2.13 was checked against a real headless run and crashed immediately: "MetaPopulation
*       cannot be cast to ISpecies" inside recompute_population_aggregates, at cycle 0, applying
*       `where` directly to an inline species union (business_small+startup_it) without first
*       assigning it to a typed list<org> variable -- confirmed a real bug, not a GAMA quirk;
*       `all_orgs` on the line above worked precisely because it WAS already assigned to a proper
*       list<org> first. Fixed by giving sme_orgs/large_orgs the same treatment.
*       Since recompute_population_aggregates is the first-declared global reflex (fires before
*       log_trajectory or either milestone logger even get a chance to run at cycle 0), this
*       almost certainly means NO data was written by any of the 58 simulations in that run --
*       not the trajectory log, not the population milestones, not the group milestones. A full
*       re-run under this fixed version is needed; nothing from that attempt should be salvageable.
* v2.15 v2.14's full 58-experiment run completed clean (zero errors across all console outputs).
*       Analysis of the real data confirmed the milestone-log fix from v2.12 works as intended --
*       Scenario 1 baseline is a clean, tight S-curve (100% by ~53 cycles, n=100), and the new SME
*       vs large-company group milestones (v2.13) show a genuinely central finding for the paper:
*       SMEs adopt FASTER than large companies early on (through ~90%) but the gap reverses
*       sharply in the tail (SME's own 95/97/99/100% milestones lag large companies' by a
*       consistent ~+10 cycles) -- a holdout-bottleneck pattern specific to the SME population,
*       not just an artifact of the earlier measurement bug. Also surfaced that per-cell sample
*       sizes were uneven in how well they support conclusions: Scenario 3's large-effect findings
*       (subsidy) were solid even at n=30, but Scenario 6's small-effect weight comparisons and
*       Scenario 7's 4-way interaction cells were not reliably resolved at n=20.
*       Given the author's report that the full 58-experiment run took roughly 1 hour and a 6-8 hour
*       budget is available, increased repeat: counts UNEVENLY rather than by a flat multiplier --
*       larger boosts where the effect sizes are smaller and need more power to resolve, smaller
*       boosts where large-effect findings are already solid: Scenario 1 100->300 (3x), Scenario 2
*       30->100/combo (3.3x), Scenario 3 30->100/combo (3.3x), Scenario 4/5 30->100/combo (3.3x),
*       Scenario 6 20->150/combo (7.5x, weakest link, biggest boost), Scenario 7 20->100/combo
*       (5x). New suite total: 8,950 simulations (was 1,860), a 4.8x overall increase, estimated
*       at ~4.8 hours at the author's reported rate -- comfortably within the stated budget.
* v2.16 The Scenario 1 baseline was written up in the extended paper as an "S-curve" without
*       actually verifying the shape -- checked, and it isn't one: the 13 milestone checkpoints
*       are monotonically accelerating throughout (no inflection point), which is a convex "long
*       tail" curve, not a classic S-shape, and the chart itself (cycle needed to reach X%,
*       X% on the axis) is the INVERSE of the conventional diffusion framing (% adopted vs.
*       cycle) besides. Checked whether the existing raw trajectory log (logged every 5 cycles)
*       could be salvaged to build the proper curve instead of re-running anything -- it can't:
*       it carries the same zombie-continuation contamination the milestone log was built to
*       avoid (data runs out to cycle 1195 when real completion averages ~46). It did reveal
*       something real and useful though: ~47.6% mean adoption is already reached by cycle 5
*       alone, meaning the existing 13-checkpoint / 5-cycle-interval resolution is too coarse to
*       see the shape of the curve's most active period at all.
*       Added a proper 1%-granularity (101-point) diffusion curve tracker, list-based rather than
*       101 separate named variables for conciseness (pct_thresholds, fine_cycle_at_pct), same
*       write-once-per-threshold pattern as the existing 13-point milestone tracker. Writes one
*       row per simulation with all 101 crossing-cycles as a single list-valued CSV cell
*       (trajectory_output_path with .csv swapped for _finecurve.csv).
*       Added Scenario_1B_HighResolutionBaseline (n=150) as a SINGLE targeted addition rather
*       than re-running the full 8,950-sim suite -- only the baseline curve-shape claim needed
*       this resolution; the other six scenarios' comparisons (bar charts, effect sizes between
*       conditions) don't depend on curve shape and were not re-run.
* v2.17 v2.16 was checked against a real headless run and crashed: "Boolean cannot be cast to
*       IExpression", confirmed a real syntax issue (not a false alarm) in the one-line
*       pct_thresholds construction using collect/range -- a more compact but riskier construct
*       than the plain loop+add pattern already proven throughout this file. Rebuilt using that
*       proven pattern instead, populated in global init rather than at declaration time.
*       Also defensively hardened the tracking reflex's list-index update (fine_cycle_at_pct[i]
*       <- cycle) to use GAML's explicit `put ... at: ... in: ...` statement instead of direct
*       bracket assignment, since it wasn't possible to isolate with certainty which of the two
*       new constructs the crash traced back to and both were new, untested syntax in this file.
*       NOT YET RE-VERIFIED against a real run.
* v2.18 v2.17's Scenario 1B ran clean (150/150) and confirmed a real, sharp initial-surge finding
*       (~35-40% mean adoption within the first 2 cycles) -- not an artefact, traced
*       mathematically to Eq.38's constant (-1.5) against the expected sum of its nine factors
*       (~1.7) at cycle 0, giving ~55% average initial adoption probability before any dynamics
*       have run. The author pointed out that -1.5 was itself a v2.0-era "correction" from the original
*       pre-fix implementation's -2, made on the assumption the deviation from the concept
*       paper's written spec was a bug -- an assumption never actually tested. Computed the same
*       expected-value reasoning under -2: ~43% average initial probability, a meaningful 13-point
*       drop that could plausibly have been an undocumented empirical adjustment by the original
*       implementer to avoid exactly this surge, not a mistake. Extracted the previously-hardcoded
*       -1.5 (appeared twice, once in check_inertia, once in idling) into a proper global,
*       sweepable parameter (desire_adopt_constant, default 1.5) rather than continuing to assert
*       either value is correct without evidence. Added three standalone comparison experiments
*       (Scenario_1C_ConstantCompare_1_5/1_75/2_0, repeat:100 each, same fine-grained 1% tracker
*       as Scenario 1B) to test this directly instead of further speculation.
* v2.19 Worked the constant question from the formula's own structure instead of just historical
*       values, per the author's suggestion. Theoretical bounds on the sigmoid argument (all
*       weights=1.0): min ~-4.6, max ~9 (using each factor's initialisation range; in_know's
*       upper bound can exceed 1 later via the "improve" mechanic, raising the effective max over
*       time). Monte Carlo simulation (2,000,000 draws) of the actual cycle-0 distribution found
*       it far narrower and specific than the theoretical range: mean 1.70, std 1.27. This is the
*       real reason neither historical constant (1.5 or 2.0) solves the surge -- both sit close
*       to this mean, so both leave 40-56% of agents above the 50% adoption threshold immediately,
*       regardless of which one is "correct" by provenance. Computed P(desire_adopt > 0.5) across
*       a range: ~27% at 2.5, ~16% at 3.0, ~8% at 3.5, ~3% at 4.0 -- the 3.0-4.0 range would make
*       immediate adoption a plausible minority "eager early mover" event rather than a near
*       coin-flip, while remaining well inside the theoretical max of 9, so eventual full adoption
*       should stay reachable via the model's own growth dynamics (prob_cost climbing as funds
*       compound, pre_mar climbing as a network effect). Added three more standalone comparison
*       experiments (Scenario_1C_ConstantCompare_3_0/3_5/4_0, same pattern) to test this
*       analytically-motivated range empirically rather than assert it without data.
* v2.20 v2.19's Scenario 1C ran clean, all six constants. Confirmed the Monte Carlo predictions
*       closely: immediate-adoption share (pct by cycle 2) fell from ~36% at C=1.5/2.0 to ~17% at
*       3.0, ~8% at 3.5, ~5% at 4.0 -- matching the simulated ~16%/8%/3% predictions well.
*       But overlaying all six curves showed something the magnitude numbers alone didn't:
*       EVERY value, including 4.0, still shows a visible jump right at the start, followed by
*       continuous deceleration -- none of them develop a genuine slow-start acceleration phase.
*       The constant only controls how big the initial jump is, not whether it exists, and it
*       comes at a real cost: mean completion time roughly doubled to tripled as the constant
*       rose (44.7 cycles at 1.5 up to 121.6 at 4.0).
*       Root cause identified: `inertia` starts at exactly 0.0 for every agent, so the whole
*       population's FIRST adoption evaluation happens at essentially the same simulation cycle --
*       a synchronised wave, not a staggered rollout. The constant changes how many agents' first
*       decision favours adoption, but can't change WHEN that first decision happens for everyone
*       at once. Discussed with the author: agreed this is worth investigating as its own dimension
*       (inertia was never touched before), scoped as an isolated look first rather than committing
*       to a full-suite re-run.
*       Extracted the hardcoded 0.0 starting inertia into a global, sweepable parameter
*       (starting_inertia). Added five standalone comparison experiments
*       (Scenario_1D_InertiaCompare_0/2/5/10/20, repeat:100 each, desire_adopt_constant held at
*       its 1.5 default so this isolates the inertia lever specifically rather than combining it
*       with the constant question), same fine-grained 1% tracker as Scenario 1B/1C.
* v2.21 v2.20's five-point inertia sweep ran clean and confirmed the surge shrinks in magnitude as
*       starting_inertia rises (0% reaching cycle-2 threshold by inertia=5), but overlaying the
*       actual curve shapes (not just the magnitude table) showed the jump doesn't disappear, it
*       moves later -- every value still shows the same sharp near-vertical rise, just at a later
*       cycle. A single shared starting_inertia delays the population's synchronised
*       first-decision wave without spreading it out, which is a different thing from what was
*       intended. Separately, found a genuine, reproducible non-monotonic anomaly: inertia=10
*       produced a mean completion time of 217.5 cycles, far above both neighbours (5: 53.8,
*       20: 92.0), driven specifically by an unusually long tail rather than a shift in the
*       majority's behaviour -- not a handful of outliers (median 215.0 tracks the mean closely,
*       full range 189-276 doesn't overlap either neighbour at all).
*       The author connected this to something concretely real-world relevant: startup ramp-up time
*       (development, recruiting) as a plausible real driver of inertia-like delay, making this
*       worth fully investigating for the paper rather than leaving as a loose end. Agreed
*       approach: pursue both leads together rather than picking one.
*       Added: (1) a finer six-point sweep bracketing the anomaly (Scenario_1D_InertiaCompare_
*       7/8/9/11/12/15) to see whether it's a real localised effect or a smoother transition the
*       original five-point sweep was too coarse to resolve; (2) genuine per-agent random starting
*       inertia (randomize_starting_inertia global, each agent draws independently from
*       [0, starting_inertia] instead of all sharing one fixed value) as Scenario 1E, three
*       experiments (5/10/20) matching a subset of Scenario 1D's values for direct fixed-vs-random
*       comparison -- this is the more direct test of genuine staggering that a shared fixed
*       value couldn't provide.
* v2.22 The author raised a genuine open question rather than assuming an answer: should inertia scale
*       with company size, and in which direction? Real organisational-behaviour arguments exist
*       both ways -- larger organisations plausibly have more bureaucratic/procedural inertia
*       (more approval layers, more stakeholders), while smaller organisations plausibly need more
*       time to build up financial resources before they can even begin implementation, despite
*       being organisationally more agile once resourced. Neither is obviously more correct, so
*       rather than pick one, both are now testable as explicit, directly comparable scenarios
*       instead of an assumption baked into the model.
*       Added starting_inertia_large / starting_inertia_sme (separate upper bounds for the same
*       large-vs-SME grouping used throughout this document) and differentiate_inertia_by_type,
*       which switches org's init{} logic from the single shared starting_inertia (Scenario 1E)
*       to these two type-specific bounds based on type_org (<=2 large, >=3 SME). Added two
*       competing-hypothesis experiments at matching [5,15] contrast magnitude (the same range
*       already exercised in Scenario 1D/1E): Scenario_1F_Bureaucracy_LargeSlow (large=slow,
*       SME=agile) and Scenario_1F_ResourceBuffer_SMESlow (SME=slow, large=agile). Both write the
*       existing SME/large group milestone log automatically (no changes needed there), so the
*       resulting SME-large gap can be compared directly against the network-connectivity-only
*       gap already documented, in both directions.
* v2.23 Implemented the single government agent the concept originally specified, replacing
*       gov_fin/gov_leg's previous independent rnd(-1,1) draws with a fixed-effects blend of a
*       shared government signal and per-agent independent variation, weighted by a per-type tie
*       strength: gov_fin <- tie*fin_mult*gov_subsidy_amount + (1-tie)*rnd(-1,1), same structure
*       for gov_leg with legal_stringency in place of gov_subsidy_amount. Design decided jointly
*       with the author across several rounds before any implementation: tie strength varies by
*       type on Triple Helix grounds (Etzkowitz and Leydesdorff 2000 -- government/industry/
*       university-research proximity as three helices of an innovation system; enterprise_medium
*       stands in for the research-institution role), legal multiplier follows NIS2's real
*       essential/important/below-threshold tiering (ties directly to the WiFi-encryption
*       regulatory discussion already in the paper), financial multiplier follows documented
*       evidence that SME-targeted subsidies are more effective than equivalent large-firm
*       support (EU Framework Programme crowding-out findings; UK's legislated SME R&D tax credit
*       differential). Tie strength and both multipliers fixed per type rather than swept, per the
*       author's explicit choice to keep this dimension out of scope for now (proposed as future
*       research) rather than let the scenario space grow further.
*       Fixed values: enterprise (tie=0.7, leg=1.0 essential-tier, fin=0.6 crowding-out),
*       enterprise_medium (tie=0.8 research-institution proximity, leg=0.7 important-tier,
*       fin=0.8), business_small/startup_it (tie=0.4 matching their lower network connectivity
*       elsewhere in the model, leg=0.3 below-NIS2-threshold, fin=1.2 SME-targeted boost).
*       Added legal_stringency as a new global, parallel to gov_subsidy_amount -- gov_leg
*       previously had a WEIGHT (gov_desire_weight_govleg, how strongly it drives desire_adopt)
*       but no independent MAGNITUDE lever of its own, unlike the financial side. Defaults to 0.0
*       (not 1.0) specifically so "no intervention" baseline scenarios keep gov_leg as symmetric
*       noise around 0, exactly as before this change, rather than silently picking up a positive
*       skew from an unrequested change to what "baseline" means.
*       Mirrored legal_stringency to gov_subsidy_amount in all 19 existing Scenario 3/7
*       experiments (both government levers now move together under the existing subsidy sweep)
*       rather than expanding those scenarios' combo count with an independent legal-magnitude
*       dimension -- same "keep it simple, defer to future research" choice as tie strength.
*       Added Scenario_1G (two small experiments, no-intervention and full-intervention) as a
*       targeted small-scale check before any large rerun -- same cautious pattern used for every
*       other new mechanism in this model, since gov_fin/gov_leg feed into Eq.5 for every
*       simulation in the suite, not just the government-specific scenarios, and this is new,
*       untested code.
* v2.24 v2.23's Scenario 1G ran clean on both conditions. No-intervention closely reproduced the
*       pre-v2.23 baseline (mean 47.5 vs 46.2 at n=300), confirming the new gov_fin/gov_leg
*       formula is neutral at defaults as intended. Full-intervention showed something genuinely
*       unexpected: the SME-large gap didn't just shrink, it reversed (+6.1 cycles under no
*       intervention to -4.7 under full intervention, SME becoming faster than large, t=-4.46) --
*       a materially different result from the pre-v2.23 mechanism, where strong subsidy nearly
*       tripled the SME gap in the same direction.
*       Traced this analytically before accepting it: hand-computed the deterministic mean
*       contribution of gov_fin+gov_leg for enterprise vs SME under full intervention (enterprise
*       2.24, SME 1.20 -- enterprise should be AHEAD, not behind) and confirmed with a 2,000,000-
*       draw Monte Carlo including the other 7 Eq.5 factors (mean desire_adopt: enterprise 0.884,
*       SME 0.738 -- same direction, enterprise still predicted ahead). Checked whether Jensen's
*       inequality (SME's noise std is exactly 2x enterprise's, given lower tie_strength) could
*       flip this via sigmoid convexity -- ruled out, since both groups' means already sit in the
*       sigmoid's concave region at cycle 0, where extra variance hurts the expected value rather
*       than helping it. Confirmed fin_matching (the separate Eq.3 funds pathway) is applied
*       uniformly across all four types, unaffected by this change, so it can't be the explanation
*       either. This rules out a static, single-cycle formula explanation entirely -- the reversal
*       has to be a dynamic, multi-cycle effect.
*       pre_mar was confirmed to be a single GLOBAL, shared signal (sum_outdegree/
*       degree_of_market_pressure), not group-specific, meaning the open question is which
*       group's early adopters drive that shared signal up first, not a separate per-group
*       pressure difference.
*       Added diagnostic columns to the existing log_trajectory reflex (current_pre_mar,
*       sum_outdegree, degree_of_market_pressure, sme_finished_adopting, large_finished_adopting,
*       nb_sme, nb_large) rather than building a new tracking mechanism. current_pre_mar is
*       recomputed inline from the two underlying globals, since pre_mar itself is a per-agent
*       attribute (numerically identical for everyone, but not directly readable from a global-
*       level reflex). Added Scenario_1H_Diagnostic_PreMarTrajectory -- identical parameters to
*       Scenario_1G's full-intervention condition, but with trajectory_log_interval set to 1
*       (every cycle, not every 5) for maximum resolution during the critical early window, given
*       the group milestone data already showed the SME advantage visible by the 50% mark (around
*       cycle 2 in this condition) -- the default interval would only have captured 1-2 points
*       before the divergence was already substantial.
* v2.25 v2.24's Scenario 1H diagnostic (per-cycle pre_mar and per-group adoption tracking) showed
*       the SME/large divergence already present at the very first decision point (cycle 2), not
*       building gradually via a pre_mar cascade -- SME 63.6% adopted vs large 57.9%, immediately.
*       This directly contradicted the static formula analysis from v2.24 (Monte Carlo predicted
*       enterprise ahead, 0.884 vs 0.738 mean desire_adopt), so the discrepancy needed a different
*       explanation. Traced the actual decision mechanism precisely: rnd_choice splits into three
*       branches (adopt / check_improvements / idle), with check_improvements and idle receiving
*       EQUAL weight (1-desire_adopt each) -- so a lower desire_adopt doesn't just mean "less
*       likely to adopt now", it means proportionally MORE probability mass lands specifically in
*       check_improvements (SME ~20.8% vs enterprise ~10.4% under full intervention), which is an
*       ACTIVE path, not a passive one.
*       At the author's request, fully audited whether check_improvements' magnitude could be
*       skewing this. Found two things worth flagging clearly: (1) improving man/emp costs HALF
*       as much as improving in_know directly, for a cross-boost to in_know of the SAME size as
*       the factor itself -- man/emp improvement is strictly more efficient; (2) more
*       significantly, in_know is not just cross-boosted once -- it's fully RECOMPUTED as
*       intitial_in_know + man + emp every time the ~2-3 cycle absorption period (status 5->4->3
*       in idling) completes, meaning man/emp's CURRENT values keep feeding into in_know
*       continuously, not as a one-time bump. Given agents routed into check_improvements more
*       often get disproportionate access to this compounding mechanism, this is a coherent,
*       mechanistically direct candidate explanation for the v2.23/v2.24 SME reversal -- not
*       necessarily a clean reflection of the government mechanism's design, but an interaction
*       with a pre-existing, long-standing part of the model (present since before this whole
*       extended-analysis phase, so plausibly relevant to earlier findings too, not flagged as
*       needing a full re-audit of everything at this time).
*       Separately, per the author's explicit decision: changed desire_adopt_constant's DEFAULT
*       from -1.5 (concept's literal specification) to -3.0, following the calibration proposal
*       already in the Discussion and conclusion (Section 8.8's 3.0-3.5 "genuinely eager early
*       mover" range). -1.5 remains fully available and still used wherever exact reproduction of
*       the concept's specification is the goal (including all six Scenario_1C comparison
*       experiments, which explicitly set their own value via `among:` and are unaffected by this
*       default change). All other experiments not explicitly overriding this parameter now use
*       -3.0 when rerun. Existing -1.5 results remain valid as their own labelled comparison
*       point, not superseded data -- both are reported side by side in the paper, per the author's
*       request to give the reader the full picture of why this change was made.
*       Also audited the check_improvements mechanism directly, at the author's request, given its
*       plausible role in the SME reversal finding. Confirmed against the original design diagram
*       (Figure 1) that improve_know being an independently-selectable third option, alongside
*       improve_man/improve_emp, doesn't match the diagram -- Employees and Management are the
*       only two boxes with incoming investment arrows, with Internal Knowledge shown as rising
*       FROM investing in either one, not as its own parallel path. Removed improve_know as a
*       selectable intention accordingly (improve_odds' rnd_choice now picks only between
*       improve_man/improve_emp); deleted the now-unreachable improving_know plan; in_know's rise
*       is otherwise unchanged (still the cross-boost plus the intitial_in_know+man+emp recompute
*       in idling), just no longer independently triggerable. This also structurally resolves the
*       "man/emp improvement is a strictly better deal than improving know directly" asymmetry
*       found during the audit -- there's no longer a "directly" to compare against.
*       Halved the magnitude at every tier in improving_man/improving_emp (e.g. the largest step,
*       for an agent below 0.2 on the factor, drops from +0.4/+0.4 combined to +0.2/+0.2), per the
*       author's concern that a single improvement cycle covered too much of the gap introduced by
*       the new -3.0 baseline constant.
*       Fixed the absorption timing to match the author's specified 4-step pattern (decide, apply,
*       idle, redecide) precisely: status was set to 5 after an improvement, giving 2 idle-
*       decrement cycles (5->4->3) before idling's redecision branch fired on the 3rd call --
*       changed to status <- 4, giving exactly 1 idle cycle (4->3) before the redecision fires on
*       the 2nd call, matching the intended 4-cycle total from the original decision.
*       COURSE-CORRECTED (same session): improve_know's removal above was reconsidered and
*       reversed after the author raised a distinction the design diagram doesn't rule out --
*       buying external knowledge (consulting, training, licensed expertise) is a genuinely
*       different strategy from investing in people, not a redundant third path to the same
*       outcome as improving man/emp. It never actually was redundant in the code either: it only
*       ever touched in_know and cost, with no cross-effect on man/emp, unlike the other two --
*       the "strictly better deal" asymmetry was real, but the fix for it is proportionate
*       cost/benefit, not removing the option entirely. Restored improve_know as the third
*       rnd_choice option in improve_odds and reinstated the improving_know plan, with the same
*       halving and status<-4 timing fix applied for consistency with improving_man/improving_emp.
*       Also restored the defensive `remove_desire(predicate:improve_know)` cleanup call in
*       improving_man/improving_emp, which had been dropped when improve_know was removed and
*       was missed when reasoning through the removal rather than caught immediately -- worth
*       noting as a concrete example of why a full three-way symmetry check matters when walking
*       back a structural change, not just re-adding the primary plan and choice branch.
*       Flagged for the paper rewrite: this entire back-and-forth (removal, then restoration with
*       a corrected rationale) is intended to be documented in the implementation section as a
*       worked example of how the design diagram was used to validate an implementation choice,
*       not smoothed over as if the final design were reached in one pass.
* v2.26 v2.25's full 84-experiment suite ran completely clean (verified: every file present, exact
*       expected row counts, zero crashes). But a targeted isolated rerun of Scenario 1 and 1B,
*       done specifically to check a suspected batch-sequencing artifact in the SME-vs-large
*       finding, instead ruled that hypothesis out and surfaced something more fundamental:
*       Scenario 1 (n=300) gave completely opposite, both highly significant results between two
*       consecutive runs (+44.9 then -55.1 cycles, t=22.38 then t=-20.50), even run in complete
*       isolation. The author raised a fair challenge -- couldn't this just be the genuine,
*       realistic high variance the C=-3.0 baseline is supposed to produce, given more agents now
*       have to grind through a stochastic, path-dependent improvement process rather than
*       adopting near-instantly? Checked directly rather than assumed either way: within the
*       -55.1 run, looked at the per-simulation (not aggregate) gap distribution. 90.7% of
*       individual simulations agreed on direction (SME faster) -- not the roughly-balanced
*       spread genuine per-simulation path-dependent variance should produce. That pattern (strong
*       agreement within one launch, opposite tendency between launches) is the signature of
*       something being decided once per launch rather than independently per replicate, not
*       designed variance. Verified seeds are NOT the cause (300 genuinely distinct seed values
*       in every run checked). Consulted GAMA's own documentation on batch RNG behaviour and
*       found a plausible, evidence-grounded mechanism: seeds are documented as guaranteed
*       distinct per replicate, but distinctness alone doesn't guarantee independent underlying
*       random STREAMS -- a randomness-generation reference (Randompack, covering RNG engineering
*       practice generally) specifically documents that naively seeding a generator like Mersenne
*       Twister from a narrow range of values (all of ours are floats in [0,1]) without properly
*       spreading them across the full internal state is a known way to get correlated streams
*       from technically-distinct seeds. No `rng:` had ever been explicitly set anywhere in this
*       model, meaning every experiment has been running on whatever GAMA's unstated default
*       resolves to in headless batch mode specifically, which may not be identical to its
*       documented GUI-context default. Added explicit `rng <- "mersenne";` (GAMA's documented
*       default, deterministic generator) to Scenario_1_RandomBaseline as a targeted, low-risk
*       test of this specific hypothesis, rather than a full-model change -- if the instability
*       persists with the generator now pinned down explicitly, that rules this out too and points
*       further upstream; if it resolves, this needs applying suite-wide.
* v2.27 Applied `rng <- "mersenne";` suite-wide (all remaining 83 experiments, Scenario 1 already
*       had it from v2.26) rather than waiting on the isolated Scenario 1 test result alone. The author
*       raised a second, complementary hypothesis worth taking equally seriously: v2.25's full
*       84-experiment suite was run as many separate, independent process launches (a single
*       continuous run isn't currently practical time-wise), and if each fresh launch derives its
*       300 replicate seeds from a correlated per-launch starting point (plausibly system-time-like
*       entropy at process start), that would explain the same observed pattern independent of
*       which RNG engine is used -- strong within-launch agreement, different tendency between
*       launches, regardless of "mersenne" vs whatever the prior default was. This is not mutually
*       exclusive with the v2.26 hypothesis; both plausibly contribute. Rather than have the author
*       choose one fix to test now and possibly need a second full run later if the other one
*       turns out to matter, applied both mitigations together: explicit rng suite-wide, combined
*       with the author's own planned move to a single continuous run (resources permitting) rather
*       than many independent launches, so a full rerun this afternoon tests both hypotheses at
*       once and -- if consistent -- doesn't need repeating for either reason.
* v2.28 v2.27's continuous 16-hour run confirmed both standing hypotheses (RNG engine, per-launch
*       entropy) were wrong: Scenario 1, embedded in the same unbroken session as every other
*       experiment, still tipped strongly in one direction (t=19.92, 88.3% within-run
*       consistency) -- ruling out anything about process/launch structure. The run itself
*       crashed with a native JVM fault (EXCEPTION_ACCESS_VIOLATION in jvm.dll) partway into
*       Scenario 6i, consistent with accumulated memory pressure over 16 hours rather than
*       anything in the model; 65 of 84 experiments completed cleanly before the crash.
*       The author connected this directly back to the concept's own process diagram: pre_mar's
*       compounding, self-reinforcing structure is not a bug at all -- it is specifically
*       designed to capture fear-of-missing-out (advertising early PQS adoption to attract
*       customers) and fear-of-losing-customers (being perceived as unsafe, e.g. a small business
*       unable to guarantee secure payment) dynamics, both mechanisms explicitly named in the
*       original concept. This reframes every "instability" finding chased since v2.25 as a
*       genuine, designed property being measured with the wrong statistic, not a defect: pooling
*       many replicates into one large-n experiment implicitly assumes a single stable population
*       mean exists to estimate, which a genuinely bistable, path-dependent process does not have.
*       Separately and importantly, market pressure (pre_mar) has been implemented identically
*       since long before v2.25 -- meaning this bistability plausibly affects every SME-related
*       finding reported earlier in this document (Scenario 3/4/5/6/7's pooled means), not only
*       the new government-agent work. Agreed approach with the author: not a full rewrite (the
*       structural findings -- network connectivity favouring large firms, government weight
*       amplifying existing sentiment, sensitivity non-monotonicity -- don't depend on which side
*       of a tip wins, and remain valid) and not silently leaving pooled-mean magnitudes standing
*       uncaveated either. Added a methodological caveat ahead of the Discussion section instead,
*       plus a corrected, gold-standard ensemble treatment of the single most load-bearing
*       finding (baseline first, government full-intervention next once baseline is confirmed
*       working) rather than redoing the full suite under the new methodology.
*       Added Scenario_1I_Ensemble_01 through _20: 20 independent, structurally identical
*       invocations (repeat:30 each, exact baseline conditions) rather than one repeat:600
*       experiment, since tipping has been observed to operate at the level of each individual
*       experiment invocation, not across replicates pooled within one -- confirmed directly by
*       the v2.27 data, where Scenario 1 tipped despite running embedded in the same unbroken
*       session as everything else. Each writes to its own output file, using the same repeated-
*       near-identical-experiment-block pattern already proven safe elsewhere in this model
*       (Scenario 1D's 11 experiments, Scenario 6's 27), rather than depending on an untested
*       XML-level per-invocation parameter injection mechanism.
* v2.29 Independence diagnostics, prompted by feedback on an earlier manuscript and by
*       an analysis of the archived v2.28 output. Across the 20 Scenario_1I invocations, replicates
*       cluster strongly by invocation: the share of runs in which large organisations finish first
*       ranges from 0.27 to 0.97 (binomial sd under independence approx. 0.09, observed 0.25;
*       chi2 = 165.6, df = 19), and about 30% of the variance of the SME-large gap lies between
*       invocations (ICC 0.30). The clustering already shows in adoption counts by cycle 5 and is
*       unrelated to seed values or replicate order. pre_mar acts within one simulation and cannot
*       make separately seeded simulations lean the same way, so something shared within one
*       experiment launch is suspected. This version changes no model dynamics. It adds:
*       (1) log_init_snapshot (default false): when true, each simulation writes one row of
*           cycle-0 attribute means per group to <output>_init.csv. The reflex only reads values
*           and draws no random numbers, so it does not alter any run.
*       (2) Diag_1_SingleRun: one replicate per launch, to be started as many separate processes.
*       (3) Diag_2_Sequential_01..06: 20 replicates each with parallel: false.
*       (4) Diag_3_Parallel_01..06: 20 replicates each with default parallelism (control).
*       Plans: plan_diag1_single.xml, plan_diag2_sequential_NN.xml, plan_diag3_parallel_NN.xml;
*       launcher: run_independence_diagnostics.bat (one headless process per plan).
* v2.30 Controlled starting populations and re-specified government support, following the
*       v2.29 diagnostics. Those showed that inside one batch launch every replicate starts from the
*       identical initial population (all logged cycle-0 attribute means equal across the 20 runs of
*       each of 12 launches, despite 20 distinct seeds), while single-run launches each get their
*       own. The seeds only drive randomness during the run. Rather than remove this, the starting
*       population is now an explicit experimental factor ("world"):
*       (1) world_seed (default 0 = off, old behaviour): when > 0, global init sets seed <- world_seed
*           before any agent is created, so the starting population depends on world_seed alone.
*           At the end of init the seed is reset for the run: with common_run_seeds (default true)
*           to world_seed * 1000 + replicate index + 1, otherwise back to GAMA's own replicate seed.
*           The same world and replicate index therefore get the same random stream in every
*           scenario (common random numbers), which makes scenario comparisons paired.
*       (2) inertia_u: every organisation now always draws one uniform number for its starting
*           inertia, scaled by the bound in force. Before, the draw happened only in the inertia
*           scenarios, which shifted every later random draw and gave those scenarios a different
*           starting population from the baseline even under the same seed.
*       (3) Government support as a budget (gov_budget_per_org, gov_target): a total budget of
*           gov_budget_per_org x number of organisations is split equally across all organisations
*           ("uniform") or across SMEs only ("sme"). Each recipient's gov_fin and fin_matching are
*           shifted up by its share. This replaces weight scaling of symmetric noise, which only
*           widened the spread of dispositions (point raised in the feedback on an earlier manuscript). The old
*           gov_subsidy_amount / weight mechanism is untouched and stays at its defaults here.
*       (4) scenario_label and world_seed are appended to the group-milestone, trajectory and
*           init-snapshot files; the init snapshot now has readable column names.
*       Experiments: V230_Check_* (verification of the seed control) and V230_<scenario>_W01_10 /
*       _W11_20 / _W21_30 (7 scenarios x 30 worlds x 10 runs). Plans: plan_v230_*.xml; launcher:
*       run_v230.bat.
* v2.31 Run-seed control moved out of init. The v2.30 check run (worlds 1-3, 5 runs each, four
*       launches) confirmed the world control: every world gave the identical starting population
*       in two separate baseline launches, the GovSME and ResourceBuffer launches differed from it
*       only in gov_fin (SME +0.9375 = 0.5 x 60 / 32) and inertia, and the three worlds differ from
*       each other. The run-seed reset at the end of init had no effect, though: the logged seed
*       was still GAMA's own replicate seed, and none of the 15 runs repeated its outcome between
*       launches A and B. GAMA evidently applies each replicate's seed after init, which also
*       explains the v2.29 finding that all replicates of one launch share a starting population.
*       The reset now happens in set_run_seed, the first global reflex, at cycle 0, before any
*       agent acts. The init-time reset is left in place but is overridden. Check again with
*       run_v231.bat check: same world and replicate index should now give identical outcomes
*       in launches A and B, and the logged seed should read world_seed x 1000 + index + 1.
*       Confirmed by the v2.31 check: all 15 runs identical between launches A and B.
* v2.32 Crash fix and output folders, after the v2.31 full run. 18 of 21 launches finished (1,800
*       runs, all complete), but launch topdown_w21_30 hung after "Boolean cannot be cast to
*       IExpression" in recompute_population_aggregates, and 9 of the 18 finished launches logged
*       1 to 4 "Cannot evaluate counted_links as the target agent is nil" errors from the same
*       reflex. Both come from GAMA's iterator operators (collect, where) evaluated every cycle
*       in parallel batch simulations: under concurrency the iterator occasionally receives a
*       wrong or nil element. Same family as the v2.5 ClassCastException in the liking
*       computation and the v2.17 collect/range error. When the error does not hang the launch,
*       the rest of the reflex is skipped for that cycle, so market pressure and adoption counts
*       stay one cycle stale in the affected run.
*       (1) recompute_population_aggregates now uses plain loops and no iterator operators. The
*           sums are taken in the same order, so values are identical. A first version looped over
*           a local list<org> variable; GAMA then compiled `x.counted_links` as an untyped access
*           and failed with a NullPointerException in every run of the first check attempt. A
*           second version looped over the species union, as compute_social_pressure does: the
*           baseline and ResourceBuffer checks then matched v2.31 run for run (45 of 45), but the
*           GovSME check hit the same NullPointerException once in each of two tries, and the
*           launch hung. The union of the four species is typed as plain agents, so GAMA looks
*           `counted_links` up by name at run time, and that lookup occasionally fails when
*           simulations run in parallel. The final version avoids the lookup: each organisation
*           adds its own values inside a per-species ask, into global running totals.
*           The full run then hung once more, in gov_sme_w01_10, with the same exception from
*           compute_social_pressure (tempOrg.type_org on the same kind of species-union loop).
*           Its per-organisation body is now the org action count_social_links, called through
*           the same per-species asks in the same order, so random draws are unchanged. The cycle-0
*           init snapshot, the last place in the global block that read other agents' attributes
*           (each.<attr> over the SME and large lists), now sums through org action
*           add_to_snapshot the same way.
*       (2) The V232 experiments write straight to Results/2_32_check/ or Results/2_32_full/
*           (folder written into each experiment's output path; a results_dir global set in the
*           experiment init was not seen by the simulations, and files still landed in the model
*           folder in the first check attempt).
*       (3) Experiments renamed V230_* -> V232_*. Launcher run_v232.bat with run_launch.ps1:
*           per-launch time limit, one retry, a row-count check of each launch's output, and
*           resume (finished launches are skipped when the launcher is started again).
*       Full run: 2,100 of 2,100 runs; all 1,800 runs shared with v2.31 identical at every
*       milestone. Two launches hung once on the same kind of exception inside the colour-distance
*       perception (myself.my_color) and completed on retry; left as is, the launcher handles it.
* v2.33 Organisation-level diagnostics, no change to the dynamics. The v2.32 analysis found that in
*       world 7 exactly one SME stays out until cycle 2,100 to 2,370 in every run of both inertia
*       scenarios, while that world is ordinary without inertia.
*       (1) log_org_detail (off by default) writes one row per organisation at cycle 0 (_orgs_init),
*           one per organisation at the end of the run (_orgs_end: adoption cycle, outdegree,
*           counted links, remaining inertia) and, every 50 cycles from cycle 100, one row per
*           organisation that has not adopted yet (_holdouts: inertia, last inertia reduction and
*           its inputs). The last inertia reduction is now kept in an attribute
*           (last_inertia_reduction) as well as the plan-local variable; same value, no new draws.
*       (2) run_index_offset (default 0) is added to the run seed, so a single world can be rerun
*           in its own launch with the seeds it had inside a 10-world launch (world 7: 60,
*           world 30: 90, world 1: 0). The diagnostic runs can therefore be checked against the
*           v2.32 runs one for one.
*       (3) Experiments V233_Diag_*: worlds 1, 7 and 30 under baseline, bureaucracy and resource
*           buffer, 10 runs each, written to Results/2_33_main/.
*       (4) Further scenarios on the same 30 worlds (10 runs each), no model change:
*           main:  decision constant 1.5 (baseline_c15); support budget 0.25 and 1.0 x N, uniform
*                  and SME-targeted (gov_uniform_b025/_b100, gov_sme_b025/_b100); support at 0.5 x N
*                  combined with resource-buffer inertia (gov_uniform_rb, gov_sme_rb).
*                  Results/2_33_main/, run_v233.bat main.
*           sens:  each of the 9 desire weights at 0.5 and 1.5 (sens_<weight>_050/_150), 30 worlds,
*                  Results/2_33_sens/, run_v233.bat sens (about 9 hours).
*           ext:   120 organisations (agent_count_scale 4) baseline and SME-targeted support on worlds
*                  1-30 (scale4_baseline, scale4_gov_sme), and worlds 31-60 for the seven v2.32
*                  scenarios. Results/2_33_ext/, run_v233.bat ext.
*       (5) The first ext attempt stopped: the 120-organisation baseline launch (100 runs) reached the
*           90-minute limit twice without finishing and without an error in the console. V233_Scale4_
*           Timing (world 1, 2 runs) measures the time per run at that size; the ext launcher now runs
*           the worlds 31-60 launches first, the timing run second, and the 120-organisation launches
*           last, with their own longer limit.
*           Cause found from the timing run (no output at all after 2 x 120 min): assign_free_location
*           draws a free point of the dot shapefile, which has 100 points, so with 120 organisations
*           init never finished. Organisations beyond the 100th now get a random location in the
*           world. Location plays no role in the dynamics (view_dist covers the whole world), and
*           runs with 100 or fewer organisations are unchanged.
*       (6) gov_uniform_rb_w01_10 did not finish in three tries (45, 45 and 120 min): 99 of 100 runs
*           completed. V233_GovUniform_RB_W07 ran world 7 alone with the same seeds (offset 60): its
*           9 finished runs are identical to the 10-world launch, and run 62 reached the 5,000-cycle
*           cap with business_small7 not adopted (projected about cycle 6,600). That run is treated
*           as right-censored. Its funds had gone to -1.22 by cycle 100, which led to the v2.34 fix.
* v2.34 Fix of the resource update (Eq.34), plus two logging fixes. Dynamics change; v2.33 results
*       are not reproduced.
*       (1) in_res was updated, whenever the pressure terms (pre_mar + pre_cus + gov_leg + gov_fin)
*           changed, as in_res * (1 - old terms) * (1 + new terms), meant as "remove the old pressure,
*           add the new". (1 - a) is not the inverse of (1 + a): resources shrank with every change,
*           and whenever the old terms exceeded 1 the factor was negative and resources changed sign.
*           Government support raises gov_fin, so this hit supported organisations more often (world
*           7: terms above 1 for 8% of organisations without support, 48% with uniform support).
*           Now in_res = in_res_base * max(0, 1 + terms), where in_res_base is the organisation's
*           resource value at its first update (the drawn value, or a hub's override). The max(0, .)
*           keeps resources at zero instead of negative when the terms fall below -1.
*       (2) Runs stopped by the cap wrote no milestone, group-milestone, fine-curve or end rows: the
*           batch 'until' stops a run at cycle max_cycle_safety_cap before its reflexes run. These
*           loggers now also fire at max_cycle_safety_cap - 1, so a censored run gets a row with -1
*           for the milestones it did not reach.
*       (3) end_simulation saved results<Simulation>.csv into the model folder in batch runs; it now
*           saves only in GUI runs.
*       (4) V234_Check_* experiments: baseline, uniform and SME-only support on worlds 1-10, and
*           resource buffer with and without uniform support on world 7 with organisation logs.
*           Output in Results/2_34_check/. Seeds as in the v2.32/v2.33 launches of the same worlds.
*       (5) Full set in v2.34 (the check moved policy effects noticeably): worlds 1-30 for the seven
*           core scenarios and the v2.33 policy variants (Results/2_34_main), worlds 31-60 and 120
*           organisations (Results/2_34_ext), and the weight sensitivity (Results/2_34_sens). Each
*           V234_* experiment copies the settings of its V232/V233 counterpart. The V232/V233
*           experiments themselves were removed from this file (138 blocks); they remain in v2.33.
* v2.35 Size-dependent starting capacity (capacity_spread). With capacity_spread = 0 the model is
*       v2.34 exactly; v2.34 results are the s = 0 case.
*       (1) In v2.34 every organisation type drew emp, man, pre_cus, in_know, in_res, cost, funds and
*           ra from the same uniform range, so SMEs and large organisations had equal group means
*           (checked over 30 worlds: no attribute differed). Now each draw u is mapped as
*           u^(3^(-s*p)), with p the type's position: enterprise +1, enterprise_medium +0.5,
*           business_small -1, startup_it -0.5 (but +0.5 for in_know and emp, IT background, and 0
*           for man); cost uses the opposite sign (large organisations face lower relative cost).
*           emp and man (range -1..1) are mapped through 0..1. The mapping is monotone and keeps the
*           full range, so every type can still take any value (some small firms well resourced,
*           some large ones poorly), only the type's distribution shifts: at s = 1 the mean of a
*           0..1 attribute is 0.75 for p = +1 and 0.25 for p = -1. Each organisation keeps its own
*           random draw and the number of draws is unchanged, so a world keeps the same
*           organisations and network and comparisons across s stay paired.
*       (2) V235_Cap* experiments: s = 0 (baseline, organisation logs, reproduces v2.34) and
*           s = 0.5, 1.0, 1.5 for baseline, uniform and SME-only support, worlds 1-30, with
*           organisation logs for size-class adoption curves. Output in Results/2_35_cap/.
*       (3) V235_Cap*_W60_* experiments: s = 0.5 and 1.0 for baseline, uniform and SME-only support on
*           worlds 31-60 (replication of the policy ranking), with organisation logs. Output in
*           Results/2_35_cap_ext/. The s = 0 comparison runs are the v2.34 worlds 31-60 runs.
* v2.36 Static network weights and joint sensitivity.
*       (1) Up to v2.35 an organisation's outdegree (its weight in market pressure) counted a link
*           only if the link's liking was positive when first seen, and liking was computed from the
*           display colours (green before deciding, blue when deciding, red after adopting). As the
*           types act in a fixed order in cycle 0, an organisation counted mainly the organisations
*           that had not yet decided, so outdegree followed the processing order (baseline means
*           26.3, 19.2, 11.0 and 3.6 of 59 links for enterprise, medium, small, startup) and the
*           type bounds hardly mattered (the random test passed with probability 0.47 to 0.49).
*           Now the liking of a link is the mean of the two organisations' trust, a link counts if
*           that liking is positive, and an organisation counts at most its type bound (N, N/2,
*           N/4, N/3). Outdegree is set once at initialisation (set_static_outdegree), draws no
*           random numbers and is the same in every scenario of a world. The denominator of market
*           pressure is the number of directed links, N(N-1). count_social_links no longer draws or
*           changes outdegree, so the random stream after initialisation differs from v2.35.
*       (2) Joint sensitivity: 40 Latin-hypercube sets (seed 2036) of the nine desire weights in
*           [0.5, 1.5] and the constant C in [2, 4] (lhs_design, lhs_set), for uniform and SME-only
*           support (b = 0.5) at capacity spread 0 and 1.0, worlds 1-10, 5 runs each. The milestone
*           rows now also record capacity_spread, desire_adopt_constant and lhs_set.
*       (3) All V234/V235 experiments are repeated as V236_* with the same worlds and settings
*           (Results/2_36_main, 2_36_ext, 2_36_sens, 2_36_cap); the v2.34 check experiments were
*           removed (5 blocks).
*       (4) Later revision without a new version number, as no batch run changes: comments and header
*           revised, GUI experiment Agent_Model reworked and Policy_Comparison added. The code outside
*           the two GUI experiments is unchanged.
* ===================================================================================
*/


model bdi_base_rnd


global {
	/*
	 * Generated couple of shapefiles which include for the testing purpose random assigned dots, 
	 * the amount is noted behind the file assignment and maximum that amount of agents can be assigned for that shapefile
	 * Agents will be placed on these dots so that they each have a unique position
	 * Can later be replaced with a graph if needed.
	 * 
	 */
	
	//file shapefile_dot <- file("../includes/35_dots/35_dots.shp");					// 35
	//file shapefile_dot <- file("../includes/7_dot.shp.shp"); 							// 7 agents
	//file shapefile_dot <- file("../includes/10-Points/entities.shp"); 					// 10 agents	
	//file shapefile_dot <- file("../includes/11-Points/entities.shp"); 				// 11 agents
	//file shapefile_dot <- file("../includes/13-Points/entities.shp"); 				// 13 agents
	//file shapefile_dot <- file("../includes/35-Points/entities.shp"); 				// 35 agents
	file shapefile_dot <- file("../includes/100-Points/entities.shp"); 				// 100 agents

	// Embedded directly in every result filename (see trajectory_output_path assignments below) so a
	// CSV always self-documents which model version produced it -- update this on every version bump.
	string model_version <- "v2.36";

	/*
	 * FIX (v2.4): 210 was a leftover workaround from the old broken batch setup, not a real
	 * modeling constant. The model is designed so `funds` grows without bound each cycle, which
	 * eventually pushes prob_cost/desire_adopt high enough to force adoption regardless of the
	 * model's other internal randomness -- so every simulation should converge to full adoption
	 * on its own given enough cycles, without needing an artificial low cap. The cap is a guard
	 * against runs that never end. A run that reaches it is right-censored: it still writes its
	 * milestone rows, with -1 for the milestones it did not reach (v2.34).
	 */
	int max_cycle_safety_cap <- 5000;

    /*
     * "organisations" is now DERIVED from the four typed sub-populations rather than an
     * independent target -- every agent created always gets a real type (enterprise/medium/
     * small/startup). This removes the base `org` species as a live agent entirely (it remains
     * only as an abstract parent for shared BDI logic/plans) and closes off the whole class of
     * "organisations != sum(nb_*)" bugs by construction instead of by convention.
     * To vary the total agent count (the article uses 60 and, as a check, 120 organisations), scale
     * `agent_count_scale` rather than setting organisations directly.
     */
    int base_nb_enterprise <- 6;														// black
    int base_nb_enterprise_medium <- 8;												// blue
    int base_nb_business_small <- 8;													// green
    int base_nb_startup_it <- 8;														// red
    int lhs_set <- -1;															// v2.36: row of lhs_design used by this run (-1 = none), see v2.36 note (2)
    // v2.36: 40 Latin-hypercube sets (d_prob_cost, d_in_know, d_precus, d_premar, d_com, d_man, d_emp, d_govleg, d_govfin, C)
    list<list<float>> lhs_design <- [
        [0.726, 0.914, 1.011, 0.613, 1.388, 0.554, 0.862, 0.733, 0.866, 2.479],
        [1.441, 1.162, 0.974, 1.357, 0.931, 1.299, 0.900, 0.600, 0.567, 3.746],
        [1.394, 0.580, 0.718, 1.342, 0.958, 0.649, 1.370, 1.040, 1.081, 2.587],
        [0.864, 0.690, 0.938, 1.012, 0.581, 0.612, 1.463, 1.404, 1.136, 3.492],
        [1.364, 1.368, 1.234, 1.031, 1.263, 0.945, 0.519, 0.607, 1.073, 3.315],
        [1.344, 0.530, 0.556, 0.768, 0.618, 1.027, 0.880, 0.564, 1.332, 2.957],
        [0.800, 1.321, 0.839, 1.484, 1.010, 0.878, 0.593, 1.237, 1.453, 2.831],
        [1.239, 1.015, 0.864, 0.882, 0.502, 1.114, 0.544, 1.482, 1.001, 2.400],
        [1.055, 0.561, 1.092, 1.450, 1.499, 1.476, 0.966, 1.107, 1.035, 3.442],
        [1.031, 1.037, 1.481, 0.518, 1.080, 0.847, 1.157, 1.383, 1.296, 3.875],
        [1.461, 0.731, 1.294, 0.949, 0.759, 0.694, 0.804, 1.192, 0.589, 2.701],
        [1.493, 0.831, 0.592, 0.782, 1.370, 0.750, 1.056, 1.132, 0.939, 3.761],
        [0.500, 1.386, 0.903, 0.826, 0.539, 1.204, 0.981, 0.807, 1.157, 3.812],
        [1.088, 1.342, 0.745, 1.296, 0.832, 0.580, 1.033, 0.510, 1.190, 2.688],
        [0.959, 0.652, 0.819, 0.547, 1.194, 1.168, 1.293, 0.544, 0.546, 3.298],
        [0.793, 0.720, 1.450, 0.721, 0.887, 1.062, 0.570, 0.661, 1.207, 3.207],
        [1.195, 1.096, 1.215, 0.595, 0.998, 1.436, 0.621, 0.993, 0.684, 3.987],
        [0.906, 1.188, 1.413, 1.399, 1.160, 0.537, 0.849, 1.360, 0.841, 3.134],
        [1.272, 1.268, 0.781, 0.810, 1.341, 1.457, 1.215, 1.218, 1.245, 3.082],
        [1.289, 0.609, 1.338, 0.731, 1.228, 1.371, 1.006, 1.339, 1.123, 2.294],
        [0.837, 0.631, 1.153, 1.316, 0.850, 1.346, 1.497, 0.769, 0.885, 3.195],
        [0.589, 1.055, 0.627, 1.449, 1.213, 1.319, 1.105, 0.628, 0.999, 2.396],
        [0.933, 1.119, 1.137, 0.999, 1.443, 0.749, 1.386, 0.694, 1.360, 2.048],
        [0.699, 1.474, 1.355, 1.054, 1.120, 0.659, 1.094, 0.827, 0.766, 3.652],
        [1.023, 0.755, 0.660, 1.216, 0.711, 1.181, 0.673, 0.867, 0.916, 2.212],
        [0.641, 0.859, 1.118, 0.965, 0.780, 0.515, 1.127, 0.909, 1.261, 3.940],
        [0.530, 0.883, 1.378, 0.920, 1.304, 1.230, 0.773, 0.930, 1.431, 2.798],
        [0.710, 0.948, 0.619, 1.163, 0.813, 1.385, 0.718, 1.465, 0.707, 3.400],
        [1.216, 0.987, 0.751, 0.650, 0.727, 0.704, 1.400, 0.724, 0.617, 3.026],
        [0.993, 1.445, 0.502, 0.670, 1.402, 1.125, 0.742, 0.959, 0.792, 2.531],
        [1.108, 1.211, 1.258, 1.268, 0.634, 1.096, 0.787, 1.081, 1.314, 3.646],
        [0.875, 0.954, 1.038, 0.564, 0.657, 1.413, 1.179, 1.051, 1.399, 2.193],
        [0.555, 1.228, 0.681, 0.856, 0.906, 0.860, 0.944, 1.281, 0.505, 2.119],
        [1.137, 1.133, 0.545, 1.094, 1.135, 0.959, 1.344, 1.254, 0.816, 3.591],
        [1.160, 0.813, 0.877, 1.193, 1.286, 0.824, 0.683, 0.783, 1.485, 3.544],
        [0.615, 0.519, 0.997, 1.132, 1.045, 0.776, 0.629, 1.005, 0.726, 2.089],
        [1.306, 1.290, 1.456, 1.412, 0.557, 0.980, 1.274, 0.900, 0.667, 2.348],
        [0.664, 0.782, 1.185, 1.237, 1.459, 1.017, 1.244, 1.437, 0.635, 2.869],
        [1.415, 1.497, 1.054, 1.119, 1.055, 1.262, 1.446, 1.314, 1.424, 2.603],
        [0.756, 1.408, 1.309, 0.684, 0.685, 0.912, 1.321, 1.161, 0.967, 2.902]];
    list<agent> net_agents <- [];												// v2.36: all organisations, in creation order (static network, v2.36 note (1))
    list<float> net_trust <- [];												// v2.36: their trust values, same order
    float capacity_spread <- 0.0;													// v2.35: size-dependent starting capacity s, see v2.35 note (1); 0 = identical distributions for all types
    int agent_count_scale <- 2;														// multiplies all four base_nb_* proportionally --
    																				// doubled from 1 (v2.9): runs are fast enough
    																				// (~10min for a 360-sim batch) to afford 60
    																				// agents instead of 30 as the new default.

    int nb_enterprise <- base_nb_enterprise * agent_count_scale;
    int nb_enterprise_medium <- base_nb_enterprise_medium * agent_count_scale;
    int nb_business_small <- base_nb_business_small * agent_count_scale;
    int nb_startup_it <- base_nb_startup_it * agent_count_scale;
    int organisations <- nb_enterprise + nb_enterprise_medium + nb_business_small + nb_startup_it;
    
    /*
     * S-CURVE DIFFUSION MILESTONES (v2.12). Standard diffusion-curve checkpoints, not just
     * time-to-100%: 5/10/20/35/50/60/75/80/90/95/97/99/100 percent of organisations adopted.
     * Lets you test hypotheses like "does strong government speed up the 50%/90% milestones
     * while slowing 100%" directly, rather than only seeing the single endpoint.
     * Thresholds use ceil() so e.g. 5% of 60 agents requires >=3 adopted, not >=2.99.
     * Recomputed from `organisations`, so these stay correct if agent_count_scale changes.
     */
    int threshold_5pct <- int(ceil(organisations * 0.05));
    int threshold_10pct <- int(ceil(organisations * 0.10));
    int threshold_20pct <- int(ceil(organisations * 0.20));
    int threshold_35pct <- int(ceil(organisations * 0.35));
    int threshold_50pct <- int(ceil(organisations * 0.50));
    int threshold_60pct <- int(ceil(organisations * 0.60));
    int threshold_75pct <- int(ceil(organisations * 0.75));
    int threshold_80pct <- int(ceil(organisations * 0.80));
    int threshold_90pct <- int(ceil(organisations * 0.90));
    int threshold_95pct <- int(ceil(organisations * 0.95));
    int threshold_97pct <- int(ceil(organisations * 0.97));
    int threshold_99pct <- int(ceil(organisations * 0.99));
    // 100% threshold is just `organisations` itself, no separate variable needed.

    // Cycle at which each milestone was first reached; -1 = not yet reached.
    int cycle_5pct <- -1;
    int cycle_10pct <- -1;
    int cycle_20pct <- -1;
    int cycle_35pct <- -1;
    int cycle_50pct <- -1;
    int cycle_60pct <- -1;
    int cycle_75pct <- -1;
    int cycle_80pct <- -1;
    int cycle_90pct <- -1;
    int cycle_95pct <- -1;
    int cycle_97pct <- -1;
    int cycle_99pct <- -1;
    int cycle_100pct <- -1;
    bool milestones_fully_logged <- false;			// write-once guard for the milestone summary row

    /*
     * FINE-GRAINED (1%) DIFFUSION CURVE (v2.16). The 13-checkpoint milestone set is enough to
     * compare scenarios against each other, but not enough to properly characterise the SHAPE of
     * the diffusion curve itself -- checked directly by comparing against the raw (uncorrected)
     * trajectory log, which showed ~47.6% mean adoption already reached by cycle 5 alone, well
     * within the gap between the 35% and 50% checkpoints. This tracks every 1% threshold (101
     * points including 0%) instead of 13, using a list rather than 101 separate named variables
     * for conciseness. Written by every experiment,
     * one row per run.
     */
    list<int> pct_thresholds <- [];		// populated in global init below via a plain loop, see reflex-free init block
    list<int> fine_cycle_at_pct <- [];		// populated in global init below, same reason
    bool fine_curve_fully_logged <- false;

    /*
     * SME vs LARGE-COMPANY DIFFUSION MILESTONES (v2.13). Directly serves the paper's stated
     * goal (per Schindler & Ruhland 2022, "The Threat of Quantum Computing to SMEs" -- SMEs are
     * less prepared for security threats than larger companies, and the concept paper's own
     * framing explicitly flags them as vulnerable): does business_small+startup_it ("SME group")
     * actually lag behind enterprise+enterprise_medium ("large group") in this model, and do the
     * intervention scenarios (government, top-down, bottom-up) close or widen that gap? Prior to
     * this, only the AGGREGATE finished_adopting was tracked -- this was never actually testable.
     * Same 13-checkpoint design as the population-wide milestones above, computed separately for
     * each group's own sub-population size (not the full organisations count).
     */
    int nb_sme <- nb_business_small + nb_startup_it;					// business_small + startup_it
    int nb_large <- nb_enterprise + nb_enterprise_medium;				// enterprise + enterprise_medium

    int sme_threshold_5pct <- int(ceil(nb_sme * 0.05));
    int sme_threshold_10pct <- int(ceil(nb_sme * 0.10));
    int sme_threshold_20pct <- int(ceil(nb_sme * 0.20));
    int sme_threshold_35pct <- int(ceil(nb_sme * 0.35));
    int sme_threshold_50pct <- int(ceil(nb_sme * 0.50));
    int sme_threshold_60pct <- int(ceil(nb_sme * 0.60));
    int sme_threshold_75pct <- int(ceil(nb_sme * 0.75));
    int sme_threshold_80pct <- int(ceil(nb_sme * 0.80));
    int sme_threshold_90pct <- int(ceil(nb_sme * 0.90));
    int sme_threshold_95pct <- int(ceil(nb_sme * 0.95));
    int sme_threshold_97pct <- int(ceil(nb_sme * 0.97));
    int sme_threshold_99pct <- int(ceil(nb_sme * 0.99));

    int large_threshold_5pct <- int(ceil(nb_large * 0.05));
    int large_threshold_10pct <- int(ceil(nb_large * 0.10));
    int large_threshold_20pct <- int(ceil(nb_large * 0.20));
    int large_threshold_35pct <- int(ceil(nb_large * 0.35));
    int large_threshold_50pct <- int(ceil(nb_large * 0.50));
    int large_threshold_60pct <- int(ceil(nb_large * 0.60));
    int large_threshold_75pct <- int(ceil(nb_large * 0.75));
    int large_threshold_80pct <- int(ceil(nb_large * 0.80));
    int large_threshold_90pct <- int(ceil(nb_large * 0.90));
    int large_threshold_95pct <- int(ceil(nb_large * 0.95));
    int large_threshold_97pct <- int(ceil(nb_large * 0.97));
    int large_threshold_99pct <- int(ceil(nb_large * 0.99));

    int sme_finished_adopting <- 0;
    int large_finished_adopting <- 0;

    int sme_cycle_5pct <- -1;
    int sme_cycle_10pct <- -1;
    int sme_cycle_20pct <- -1;
    int sme_cycle_35pct <- -1;
    int sme_cycle_50pct <- -1;
    int sme_cycle_60pct <- -1;
    int sme_cycle_75pct <- -1;
    int sme_cycle_80pct <- -1;
    int sme_cycle_90pct <- -1;
    int sme_cycle_95pct <- -1;
    int sme_cycle_97pct <- -1;
    int sme_cycle_99pct <- -1;
    int sme_cycle_100pct <- -1;

    int large_cycle_5pct <- -1;
    int large_cycle_10pct <- -1;
    int large_cycle_20pct <- -1;
    int large_cycle_35pct <- -1;
    int large_cycle_50pct <- -1;
    int large_cycle_60pct <- -1;
    int large_cycle_75pct <- -1;
    int large_cycle_80pct <- -1;
    int large_cycle_90pct <- -1;
    int large_cycle_95pct <- -1;
    int large_cycle_97pct <- -1;
    int large_cycle_99pct <- -1;
    int large_cycle_100pct <- -1;

    bool group_milestones_fully_logged <- false;		// write-once guard, mirrors milestones_fully_logged above
    
    list save_adopt <- ["\n", "Agents", organisations, "\n", "Monat", "agents adopted PQS","\n"]; 											// List for exporting a .csv when each agent changed their status to PQS
    int plot_data <- 0;	
    int last_adopt <-0;
    int save_once <-1;																//
    float sum_outdegree <- -0.000000000000001;											// social link sum of all outdegree values
    float degree_of_market_pressure <- 0.00001;
    int finished_adopting <- 0;
    map<string, float> snap_sum <- [];		// v2.32: sums for write_init_snapshot
    bool log_org_detail <- false;			// v2.33: organisation-level diagnostic logs
    bool org_end_logged <- false;
    int run_index_offset <- 0;				// v2.33: added to the run seed, see v2.33 note (2)
    int agg_links <- 0;						// v2.32: running totals filled by recompute_population_aggregates
    int agg_outdegree <- 0;
    int agg_adopted <- 0;
    int agg_sme_adopted <- 0;
    int agg_large_adopted <- 0;
    
    list agents_location;																// on what point the agent is assigned
  
  

    list<int> adopting_status;
    list<int> adopting_status_enterprise;
    list<int> adopting_status_enterprise_medium;    
    list<int> adopting_status_business_small;
    list<int> adopting_status_startup_it;
            																			// list of agents that switched to PQS
    int adopt_status <- sum(adopting_status);
    int adopt_status_enterprise <- sum(adopting_status_enterprise);											// number of agents that switched to PQS
    int adopt_status_enterprise_medium <- sum(adopting_status_enterprise_medium);	
    int adopt_status_business_small <- sum(adopting_status_business_small);	
    int adopt_status_startup_it <- sum(adopting_status_startup_it);	
           
    market the_market;																	// needed to calculate the market pressure
    geometry shape <- envelope(shapefile_dot);

	// --- performance switches for batch / headless runs ---
	bool enable_link_visualization <- true;		// turn off in batch experiments: link drawing is purely cosmetic
	int csv_flush_every <- 0;						// 0 = only write CSV once, at end_simulation. >0 = also flush every N cycles.

	// --- batch CSV logging (safe pattern for concurrent replicates) ---
	// v2.30: starting population ("world") as an explicit factor, see v2.30 note (1)
	float world_seed <- 0.0;						// > 0: starting population is drawn from this seed alone
	bool common_run_seeds <- true;					// run seed = world_seed * 1000 + replicate index + run_index_offset + 1, set in set_run_seed
	string scenario_label <- "";					// written to the output files
	// v2.30: government support as a fixed budget
	float gov_budget_per_org <- 0.0;				// b: total budget = this x number of organisations
	string gov_target <- "none";					// "none" | "uniform" (all organisations) | "sme" (SMEs only)
	bool log_init_snapshot <- false;				// v2.29: diagnostic experiments set this true; writes cycle-0 means per run
	bool is_batch <- false;						// each batch experiment sets this true in its init
	int trajectory_log_interval <- 5;				// log every N cycles (not every cycle -- keeps row counts sane
													// across hundreds of replicates while still resolving the
													// diffusion curve's shape, not just its endpoint)
	string trajectory_output_path <- model_version + "_scenario_output.csv";	// each experiment overrides this in its init

	// --- scenario switches & parameters (concept paper, "Future simulation scenarios") ---
	// Scenario 3 now drives the real Eq.34/35/38 government pathways instead of a crude multiplier:
	float gov_subsidy_amount <- 0.0;				// [0,1] applied to every org's fin_matching (Eq.35) and, since v2.23, part of gov_fin (see below).
													// Used by the Scenario_* experiments only; the V236_* experiments use gov_budget_per_org
	float gov_desire_weight_govfin <- 1.0;			// applied to every org's d_govfin (Eq.38) -- how strongly funding incentive drives desire_adopt
	float gov_desire_weight_govleg <- 1.0;			// applied to every org's d_govleg (Eq.38) -- how strongly legal mandate drives desire_adopt

	/*
	 * SINGLE GOVERNMENT AGENT (v2.23). Previously gov_fin and gov_leg were independent rnd(-1,1)
	 * draws per agent, with no shared government "stance" and no network structure to government
	 * influence at all -- despite the concept's own framing of a single governmental actor with
	 * social ties to the population. Implemented as a fixed-effects blend rather than an actual
	 * new agent with its own explicit social-network links (a literal central agent would need
	 * link-based influence propagation matching the org-to-org network exactly, a substantially
	 * larger change): gov_fin and gov_leg are now a weighted blend of a shared government signal
	 * and each agent's own independent variation, with the blend weight (tie_strength) and two
	 * multipliers fixed per organisation type rather than swept, per the design agreed with the
	 * author -- tie strength varies by type on Triple Helix grounds (Etzkowitz and Leydesdorff 2000:
	 * government, industry, and university/research-institution proximity as the three "helices"
	 * of an innovation system; enterprise_medium stands in for the research-institution role here),
	 * legal exposure multiplier follows NIS2's real essential/important/below-threshold tiering
	 * and
	 * financial multiplier follows the evidence that R&D subsidies add more in small than in large
	 * firms (crowding-out and UK R&D tax credit studies). legal_stringency is added as gov_leg's
	 * counterpart to gov_subsidy_amount -- gov_leg previously had a WEIGHT (how strongly it drives
	 * desire_adopt) but no independent MAGNITUDE lever of its own, unlike the financial side.
	 */
	float legal_stringency <- 0.0;					// [0,1]-ish magnitude of government legal/regulatory pressure, parallel to gov_subsidy_amount
													// defaults to 0.0 (not 1.0) specifically so it matches gov_subsidy_amount's convention:
													// "no active intervention" baseline scenarios keep gov_leg as symmetric noise around 0,
													// exactly as before this change, rather than silently picking up a positive skew.
													// Both magnitudes are 0 in all V236_* experiments.

	// Scenario 2 override globals -- GAMA batch `parameter var:` must bind to a GLOBAL, not a species
	// attribute, so these mirror org.d_prob_cost / org.d_in_know and get pushed onto every agent at init.
	float override_d_prob_cost <- 1.0;
	float override_d_in_know <- 1.0;

	/*
	 * Sign convention: older comments quote the constant with its sign in the formula (-1.5, -3.0).
	 * The variable holds the positive value C, which is subtracted (default C = 3.0).
	 *
	 * BASELINE CHANGE (v2.25): moving the default from -1.5 (the concept's literal specification)
	 * to -3.0, following a calibration analysis of the starting distribution (see v2.19 and v2.25):
	 * -1.5 leaves 56% of agents above the 50% adoption threshold before any dynamics have run
	 * (Monte Carlo, mean 1.7 / std 1.27 for the sigmoid argument at cycle 0); -3.0 reduces this
	 * to a small minority (~16%, matching the 3.0-3.5 "genuinely eager early mover" range
	 * identified in that analysis), while remaining within reach of the model's own growth
	 * dynamics over time. -1.5 remains available (and used) wherever exact reproduction of the
	 * concept's original specification is the goal. All experiments from this point use -3.0 as the
	 * baseline; V236_Baseline_C15_* runs C = 1.5 as a labelled comparison.
	 */
	float desire_adopt_constant <- 3.0;			// C in Eq.38 (subtracted); 1.5 = concept paper

	/*
	 * FIX/QUESTION RAISED (v2.18): Eq.38's constant term. The original (pre-fix) implementation
	 * used -2 here; the concept paper's own written specification gives -1.5, and this was
	 * changed to -1.5 as part of the v2.0 formula-correction pass, on the assumption that the
	 * deviation was an implementation bug. That assumption was never actually tested. Given the
	 * initial-surge finding (see v2.16 to v2.18 -- ~55% average initial
	 * adoption probability at cycle 0 under -1.5, vs. ~43% under the original -2, computed from
	 * the same expected-value reasoning), it's equally plausible the original implementer chose
	 * -2 deliberately, empirically, to avoid exactly this surge, and never documented it as a
	 * departure from spec. Exposed here as a global, sweepable parameter rather than a hardcoded
	 * literal so both values (and others) can be compared directly instead of asserting either
	 * is correct without evidence.
	 */

	/*
	 * STARTING INERTIA (v2.20). inertia starts at exactly 0.0 for every agent by default, meaning
	 * check_inertia's `if inertia <= 0` condition is satisfied almost immediately for the whole
	 * population simultaneously (inertia_reduction only needs to be positive once to cross, and
	 * for most agents it already is on the very first evaluation) -- this synchronised "wave" of
	 * simultaneous first decisions is the structural reason the initial-surge finding (v2.16 to
	 * v2.19) persists across every desire_adopt_constant value tested: the
	 * constant only controls how many agents' first decision favours immediate adoption, not
	 * whether that first decision happens for everyone at once. Raising the STARTING inertia
	 * (even as a single fixed value shared by every agent, not yet a per-agent random draw) should
	 * still stagger the population, since inertia_reduction itself is agent-specific -- a higher
	 * threshold requires more cumulative reduction, and each agent's own reduction rate differs,
	 * which should compound into real variance in when each agent first becomes eligible to
	 * decide, rather than nearly everyone crossing in a single cycle regardless of their rate.
	 * Exposed as a global, sweepable parameter for direct comparison rather than assumed.
	 */
	float starting_inertia <- 0.0;					// default matches the original/current behaviour
	bool randomize_starting_inertia <- false;		// when true, each agent draws its own starting inertia
													// from [0, starting_inertia] instead of all sharing
													// the same fixed value -- see org's init{} block.

	/*
	 * TYPE-DIFFERENTIATED STARTING INERTIA (v2.22). Real organisational-behaviour arguments exist
	 * in BOTH directions for how inertia should scale with company size, and neither is obviously
	 * more correct: larger organisations plausibly have more bureaucratic/procedural inertia
	 * (longer approval chains, more stakeholders), while smaller organisations plausibly need more
	 * time to build up the financial resources to even begin implementation, despite being
	 * organisationally more agile once resourced. Rather than assume either direction, both are
	 * exposed as separate, directly comparable scenarios: starting_inertia_large and
	 * starting_inertia_sme let the large-company and SME groups (the same grouping used
	 * throughout this model: enterprise+enterprise_medium vs. business_small+startup_it) draw
	 * from DIFFERENT ranges. differentiate_inertia_by_type switches org's init{} logic from the
	 * single shared starting_inertia (Scenario 1E) to these two type-specific bounds instead.
	 */
	float starting_inertia_large <- 0.0;			// upper bound for enterprise + enterprise_medium
	float starting_inertia_sme <- 0.0;				// upper bound for business_small + startup_it
	bool differentiate_inertia_by_type <- false;	// when true (and randomize_starting_inertia is
													// also true), use the two type-specific bounds
													// above instead of the single shared starting_inertia

	// Scenario 6 (sensitivity screen) override globals -- same pattern, covering the remaining
	// desire_adopt (Eq.38) weights not already exposed above (govfin/govleg reuse the Scenario 3
	// globals since they mean the same thing).
	float override_d_precus <- 1.0;
	float override_d_premar <- 1.0;
	float override_d_com <- 1.0;
	float override_d_man <- 1.0;
	float override_d_emp <- 1.0;

	bool scenario_topdown <- false;				// Scenario 4
	int nb_topdown_hubs <- 2;

	bool scenario_bottomup <- false;				// Scenario 5
	float bottomup_eager_share <- 0.3;				// share of each SME type; the count is cut to a whole number, so
													// 0.3 x 16 = 4.8 gives 4 per type, i.e. 8 of 32 SMEs (25%) at scale 2

	/*
	 * single place-finding action, replacing 5x duplicated inline blocks.
	 * still O(n) worst case against agents_location, but at least it exists once
	 * and is easy to swap for an unused-index pool if agent counts grow much further.
	 */
	point assign_free_location {
		// v2.33: the dot shapefile has 100 points. With more organisations than points the loop below
		// never ends (120 organisations hung in init). Extra organisations get a random location in
		// the world instead; with 100 or fewer organisations nothing changes and no extra draws happen.
		if length(agents_location) >= length(dot) {
			point extra_position <- any_location_in(shape);
			agents_location <- agents_location + extra_position;
			return extra_position;
		}
		point position <- any_location_in(one_of(dot));
		loop while: agents_location contains position {
			position <- any_location_in(one_of(dot));
		}
		agents_location <- agents_location + position;
		return position;
	}


	/*
	 * all intentions available to the agent
	 */
	 
    predicate overcome_inertia <- new_predicate("overcome inertia");
    predicate adopt <- new_predicate("adopting new PQS-Encryption");
    predicate idle <- new_predicate("will not be adopting new PQS-Encryption");
    predicate check_improvements <- new_predicate("improving probability of adoption");
    predicate improve_know <- new_predicate("improving internal knowledge");
    predicate improve_man <- new_predicate("improving management");
    predicate improve_emp <- new_predicate("improving employes");
    
    init {
    	/*
    	 * To reproduce a population and run, set world_seed (see below) rather than a seed here.
    	 */

   		// v2.30: the starting population depends on world_seed alone (see v2.30)
   		float gama_run_seed <- seed;
   		if world_seed > 0 {
   			seed <- world_seed;
   		}
   		
   		/*
   		 * FIX (v2.17): the previous one-line construction of pct_thresholds using collect/range
   		 * threw "Boolean cannot be cast to IExpression" on a real headless run -- confirmed a real
   		 * syntax issue with that construct in this GAMA version, not a false alarm. Rebuilt using
   		 * the same plain loop+add pattern already proven to work throughout this file, rather than
   		 * the more compact but riskier collect/range syntax.
   		 */
   		loop i from: 0 to: 100 {
   			add int(ceil(organisations * i / 100.0)) to: pct_thresholds;
   			add -1 to: fine_cycle_at_pct;
   		}
   		
		create dot from: shapefile_dot;
        create market {
            the_market <- self;    
        }
        
		/*
		 * creating all agents
		 * the number of agents per type is base_nb_* x agent_count_scale; every agent has one of the four types
		 * starting values are drawn when an agent is created, including its starting inertia (org init)
		 * agents are placed on any point of the shapefile that is still free (see assign_free_location)
		 * 
		 */
		 
        create enterprise number: nb_enterprise {
        	location <- world.assign_free_location();
    	}
        create enterprise_medium number: nb_enterprise_medium {
        	location <- world.assign_free_location();
    	}
        create business_small number: nb_business_small {
        	location <- world.assign_free_location();
    	}
        create startup_it number: nb_startup_it {
        	location <- world.assign_free_location();
    	}
    	// v2.36: joint sensitivity, see v2.36 note (2). Uses no random numbers.
    	if lhs_set >= 0 {
    		list<float> lhs_row <- lhs_design[lhs_set];
    		override_d_prob_cost <- lhs_row[0]; override_d_in_know <- lhs_row[1]; override_d_precus <- lhs_row[2];
    		override_d_premar <- lhs_row[3]; override_d_com <- lhs_row[4]; override_d_man <- lhs_row[5]; override_d_emp <- lhs_row[6];
    		gov_desire_weight_govleg <- lhs_row[7]; gov_desire_weight_govfin <- lhs_row[8]; desire_adopt_constant <- lhs_row[9];
    	}
    	// v2.36: static network weights, see v2.36 note (1). Uses no random numbers.
    	net_agents <- []; net_trust <- [];
    	ask enterprise parallel: false { net_agents <- net_agents + self; net_trust <- net_trust + trust; }
    	ask enterprise_medium parallel: false { net_agents <- net_agents + self; net_trust <- net_trust + trust; }
    	ask business_small parallel: false { net_agents <- net_agents + self; net_trust <- net_trust + trust; }
    	ask startup_it parallel: false { net_agents <- net_agents + self; net_trust <- net_trust + trust; }
    	ask enterprise parallel: false { do set_static_outdegree; }
    	ask enterprise_medium parallel: false { do set_static_outdegree; }
    	ask business_small parallel: false { do set_static_outdegree; }
    	ask startup_it parallel: false { do set_static_outdegree; }
    	// NOTE: base `org` species is intentionally never instantiated directly -- every agent
    	// created above always has a concrete type. `org` exists only as an abstract parent
    	// carrying the shared BDI plans/rules that enterprise/medium/small/startup all inherit.

    	/*
    	 * Scenario 3 (government influence): now uses the real per-factor pathways restored above --
    	 * gov_subsidy_amount injects actual funds via fin_matching (Eq.35), while
    	 * gov_desire_weight_govfin / gov_desire_weight_govleg tune how strongly financial incentive vs.
    	 * legal mandate drive desire_adopt (Eq.38), independent of everything else.
    	 * Still a simplification vs. a real `government` agent with its own social link to every org
    	 * (see the comment on the Scenario_3 experiments below), but no longer a hack --
    	 * these are the paper's own equation terms, just applied uniformly rather than via a dedicated agent.
    	 */
    	if gov_subsidy_amount > 0 or gov_desire_weight_govfin != 1.0 or gov_desire_weight_govleg != 1.0 {
    		ask enterprise+enterprise_medium+business_small+startup_it parallel: false {
    			fin_matching <- gov_subsidy_amount;
    			d_govfin <- gov_desire_weight_govfin;
    			d_govleg <- gov_desire_weight_govleg;
    		}
    	}

    	/* Scenario 2 (improved runs): push global override weights onto every agent, same pattern. */
    	if override_d_prob_cost != 1.0 or override_d_in_know != 1.0 {
    		ask enterprise+enterprise_medium+business_small+startup_it parallel: false {
    			d_prob_cost <- override_d_prob_cost;
    			d_in_know <- override_d_in_know;
    		}
    	}

    	/* Scenario 6 (sensitivity screen): remaining desire_adopt (Eq.38) weights, same pattern. */
    	if override_d_precus != 1.0 or override_d_premar != 1.0 or override_d_com != 1.0
    		or override_d_man != 1.0 or override_d_emp != 1.0 {
    		ask enterprise+enterprise_medium+business_small+startup_it parallel: false {
    			d_precus <- override_d_precus;
    			d_premar <- override_d_premar;
    			d_com <- override_d_com;
    			d_man <- override_d_man;
    			d_emp <- override_d_emp;
    		}
    	}

    	/*
    	 * Scenario 4 (top-down influence): a handful of enterprise agents get pushed toward
    	 * near-maximal internal factors so they adopt early and then contribute to market
    	 * pressure. Note: emp, man, in_res and ra take effect; the in_know value set here (and in the
    	 * bottom-up scenario) is replaced at the first update, which recomputes in_know from the
    	 * drawn intitial_in_know plus man and emp.
    	 */
    	if scenario_topdown {
    		ask nb_topdown_hubs among enterprise {
    			emp <- 0.9; man <- 0.9; in_know <- 0.9; in_res <- 0.9; ra <- 0.9;
    		}
    	}

    	/*
    	 * Scenario 5 (bottom-up influence): a configurable share of small/startup agents
    	 * (whole numbers only, see bottomup_eager_share) are set up as eager early adopters to represent
    	 * "multiple adoption-interested companies" generating pressure from below.
    	 */
    	if scenario_bottomup {
    		ask (bottomup_eager_share * length(business_small)) among business_small {
    			emp <- 0.85; man <- 0.85; in_know <- 0.85; in_res <- 0.85;
    		}
    		ask (bottomup_eager_share * length(startup_it)) among startup_it {
    			emp <- 0.85; man <- 0.85; in_know <- 0.85; in_res <- 0.85;
    		}
    	}

    	/*
    	 * v2.30 GOVERNMENT SUPPORT AS A BUDGET. The total budget (gov_budget_per_org x number of
    	 * organisations) is split equally across the recipients: all organisations ("uniform") or
    	 * SMEs only ("sme"). Each recipient's financial disposition (gov_fin) and matched funds
    	 * (fin_matching, Eq.35) rise by its share. Uses no random numbers.
    	 */
    	if (gov_budget_per_org > 0) and (gov_target != "none") {
    		list<org> all_orgs <- enterprise+enterprise_medium+business_small+startup_it;
    		list<org> recipients <- (gov_target = "sme") ? (business_small+startup_it) : all_orgs;
    		float per_recipient <- gov_budget_per_org * length(all_orgs) / length(recipients);
    		ask recipients parallel: false {
    			gov_fin <- gov_fin + per_recipient;
    			fin_matching <- fin_matching + per_recipient;
    		}
    	}

    	// v2.30: reset the seed for the run itself. Without effect in batch runs, where GAMA applies the
    	// replicate's seed after init; the reflex set_run_seed does the work (see v2.31).
    	if world_seed > 0 {
    		if common_run_seeds {
    			seed <- world_seed * 1000.0 + int(self) + run_index_offset + 1;
    		} else {
    			seed <- gama_run_seed;
    		}
    	}
    }
    /*
     * the social network: every organisation is a vertex with a directed link to every other one
     * the outdegree is the number of links that count as influence. It is set once at initialisation
     * (org action set_static_outdegree, v2.36): links with positive liking, up to a bound by type:
     * 		enterprise = maximum outdegree = number of total agents (organisations)
     * 		enterprise medium = maximum outdegree = half the number of total agents
     * 		small business = maximum outdegree = 1/4th the number of total agents
     * 		startup = maximum outdegree = 1/3rd the number of total agents
     * 
     * if enable_link_visualization is on, the links are drawn in the colour of the origin's type
     * 		enterprise = black
     * 		enterprise medium = blue
     * 		small business = green
     * 		startup = red  
     */
    
    /*
     * HISTORY (before v2.36; the outdegree is now static and degree_of_market_pressure is the constant
     * N(N-1), so nothing is accumulated any more, see v2.36 note (1)).
     * FIX (important correctness issue, not just performance): compute_social_pressure was previously gated
     * entirely behind enable_link_visualization, but it does two different jobs that got conflated --
     * (1) drawing the link lines (purely cosmetic), and (2) incrementing tempOrg.outdegree and
     * degree_of_market_pressure (functional -- pre_mar = sum_outdegree/degree_of_market_pressure
     * depends on this directly). Gating the whole thing off for batch runs would have silently broken
     * pre_mar in every batch experiment (degree_of_market_pressure would never grow past its epsilon
     * init, blowing pre_mar up once any agent adopts). Split below: the accounting always runs; only
     * the socialLinkRepresentation agent creation (visual) is gated.
     *
     * Also fixes the real O(n^2)-per-cycle cost: previously, "does this link already exist" was
     * answered by scanning the *entire, ever-growing* socialLinkRepresentation population for every
     * (origin, destination) pair, every cycle. Replaced with a per-agent `counted_links` list --
     * each org only checks its own (small, bounded) list of already-processed destinations.
     */
    /*
     * FIX (v2.7), root cause confirmed empirically: the diagnostic run (Scenario 3's baseline
     * combo isolated to 30 replicates, matching Scenario 1's scale) converged in a median of 70
     * cycles -- vs. the SAME nominal parameters showing 1198 cycles when run inside the full
     * 360-simulation Scenario 3 batch, and 150-245 cycles inside Scenario 1's 100-simulation
     * batch. That ordering is perfectly monotonic with batch size (30 sims -> 68 mean, 100 sims ->
     * ~190 mean, 360 sims -> 1198 mean), which is not explainable by ordinary randomness --
     * something is leaking across concurrently-running simulations, scaling with how many run
     * together. degree_of_market_pressure and sum_outdegree were both raw `global`-scope floats
     * incrementally accumulated over the course of a run (`+ 1` / `+ outdegree` each time a new
     * pair/adoption is processed) -- exactly the pattern that would be vulnerable if GAMA's batch
     * execution isn't isolating simulation-level state as cleanly as normal semantics promise
     * (the same category of issue already confirmed with do pause; pausing the shared scheduler
     * instead of one simulation).
     * Fix: stop incrementally accumulating these as raw globals. Recompute both FRESH every cycle
     * as aggregates over the current simulation's own agent population instead -- species
     * populations (enterprise, business_small, etc.) are basic simulation semantics, isolated per
     * replicate far more fundamentally than an arbitrarily-mutated global float, so deriving the
     * aggregate from them each cycle is robust regardless of whether the incremental-global
     * pattern leaks. finished_adopting -- the variable the `until:` stopping condition itself
     * depends on -- used the identical incremental-global pattern and is fixed the same way here,
     * even though it wasn't directly implicated by the pre_mar evidence: given how central it is
     * to every result gathered so far, it wasn't worth leaving as a possible remaining risk.
     */
    // v2.31: GAMA applies each replicate's own seed after init, so the run seed is set here,
    // at cycle 0, before any agent acts (see v2.31). Draws no random numbers itself.
    reflex set_run_seed when: (cycle = 0) and (world_seed > 0) and common_run_seeds {
        seed <- world_seed * 1000.0 + int(self) + run_index_offset + 1;
    }

    reflex recompute_population_aggregates {
        // v2.32: no iterator operators and no `x.attribute` access on a loop variable (see
        // v2.32). Each organisation adds its own values inside an ask, species by species, in the
        // same order as the old enterprise+enterprise_medium+business_small+startup_it union.
        agg_links <- 0;
        agg_outdegree <- 0;
        agg_adopted <- 0;
        agg_sme_adopted <- 0;
        agg_large_adopted <- 0;
        ask enterprise parallel: false {
            agg_links <- agg_links + length(counted_links);
            if (status = 8) {
                agg_outdegree <- agg_outdegree + outdegree;
                agg_adopted <- agg_adopted + 1;
                agg_large_adopted <- agg_large_adopted + 1;
            }
        }
        ask enterprise_medium parallel: false {
            agg_links <- agg_links + length(counted_links);
            if (status = 8) {
                agg_outdegree <- agg_outdegree + outdegree;
                agg_adopted <- agg_adopted + 1;
                agg_large_adopted <- agg_large_adopted + 1;
            }
        }
        ask business_small parallel: false {
            agg_links <- agg_links + length(counted_links);
            if (status = 8) {
                agg_outdegree <- agg_outdegree + outdegree;
                agg_adopted <- agg_adopted + 1;
                agg_sme_adopted <- agg_sme_adopted + 1;
            }
        }
        ask startup_it parallel: false {
            agg_links <- agg_links + length(counted_links);
            if (status = 8) {
                agg_outdegree <- agg_outdegree + outdegree;
                agg_adopted <- agg_adopted + 1;
                agg_sme_adopted <- agg_sme_adopted + 1;
            }
        }
        degree_of_market_pressure <- 0.00001 + organisations * (organisations - 1);	// v2.36: all links, constant (v2.36 note (1))
        sum_outdegree <- -0.000000000000001 + agg_outdegree;
        finished_adopting <- agg_adopted;
        sme_finished_adopting <- agg_sme_adopted;
        large_finished_adopting <- agg_large_adopted;
    }

    /*
     * SME vs LARGE-COMPANY MILESTONE TRACKING (v2.13), same pattern as the population-wide
     * track_diffusion_milestones reflex -- runs every cycle, captures each threshold's exact
     * crossing cycle for both groups independently.
     */
    reflex track_group_diffusion_milestones when: not group_milestones_fully_logged {
        if (sme_cycle_5pct = -1) and (sme_finished_adopting >= sme_threshold_5pct) { sme_cycle_5pct <- cycle; }
        if (sme_cycle_10pct = -1) and (sme_finished_adopting >= sme_threshold_10pct) { sme_cycle_10pct <- cycle; }
        if (sme_cycle_20pct = -1) and (sme_finished_adopting >= sme_threshold_20pct) { sme_cycle_20pct <- cycle; }
        if (sme_cycle_35pct = -1) and (sme_finished_adopting >= sme_threshold_35pct) { sme_cycle_35pct <- cycle; }
        if (sme_cycle_50pct = -1) and (sme_finished_adopting >= sme_threshold_50pct) { sme_cycle_50pct <- cycle; }
        if (sme_cycle_60pct = -1) and (sme_finished_adopting >= sme_threshold_60pct) { sme_cycle_60pct <- cycle; }
        if (sme_cycle_75pct = -1) and (sme_finished_adopting >= sme_threshold_75pct) { sme_cycle_75pct <- cycle; }
        if (sme_cycle_80pct = -1) and (sme_finished_adopting >= sme_threshold_80pct) { sme_cycle_80pct <- cycle; }
        if (sme_cycle_90pct = -1) and (sme_finished_adopting >= sme_threshold_90pct) { sme_cycle_90pct <- cycle; }
        if (sme_cycle_95pct = -1) and (sme_finished_adopting >= sme_threshold_95pct) { sme_cycle_95pct <- cycle; }
        if (sme_cycle_97pct = -1) and (sme_finished_adopting >= sme_threshold_97pct) { sme_cycle_97pct <- cycle; }
        if (sme_cycle_99pct = -1) and (sme_finished_adopting >= sme_threshold_99pct) { sme_cycle_99pct <- cycle; }
        if (sme_cycle_100pct = -1) and (sme_finished_adopting >= nb_sme) { sme_cycle_100pct <- cycle; }

        if (large_cycle_5pct = -1) and (large_finished_adopting >= large_threshold_5pct) { large_cycle_5pct <- cycle; }
        if (large_cycle_10pct = -1) and (large_finished_adopting >= large_threshold_10pct) { large_cycle_10pct <- cycle; }
        if (large_cycle_20pct = -1) and (large_finished_adopting >= large_threshold_20pct) { large_cycle_20pct <- cycle; }
        if (large_cycle_35pct = -1) and (large_finished_adopting >= large_threshold_35pct) { large_cycle_35pct <- cycle; }
        if (large_cycle_50pct = -1) and (large_finished_adopting >= large_threshold_50pct) { large_cycle_50pct <- cycle; }
        if (large_cycle_60pct = -1) and (large_finished_adopting >= large_threshold_60pct) { large_cycle_60pct <- cycle; }
        if (large_cycle_75pct = -1) and (large_finished_adopting >= large_threshold_75pct) { large_cycle_75pct <- cycle; }
        if (large_cycle_80pct = -1) and (large_finished_adopting >= large_threshold_80pct) { large_cycle_80pct <- cycle; }
        if (large_cycle_90pct = -1) and (large_finished_adopting >= large_threshold_90pct) { large_cycle_90pct <- cycle; }
        if (large_cycle_95pct = -1) and (large_finished_adopting >= large_threshold_95pct) { large_cycle_95pct <- cycle; }
        if (large_cycle_97pct = -1) and (large_finished_adopting >= large_threshold_97pct) { large_cycle_97pct <- cycle; }
        if (large_cycle_99pct = -1) and (large_finished_adopting >= large_threshold_99pct) { large_cycle_99pct <- cycle; }
        if (large_cycle_100pct = -1) and (large_finished_adopting >= nb_large) { large_cycle_100pct <- cycle; }
    }

    /*
     * Writes ONE summary row per simulation, once, when BOTH groups have finished (or the safety
     * cap is hit) -- same write-once/derived-path pattern as log_diffusion_milestones. Path:
     * trajectory_output_path with .csv swapped for _group_milestones.csv.
     */
    reflex log_group_diffusion_milestones when: (not group_milestones_fully_logged)
        and (((sme_finished_adopting >= nb_sme) and (large_finished_adopting >= nb_large)) or (cycle >= max_cycle_safety_cap - 1)) {
        group_milestones_fully_logged <- true;
        int replicate_index <- int(self);
        string group_milestone_path <- copy_between(trajectory_output_path, 0, length(trajectory_output_path) - 4)
            + "_group_milestones.csv";
        save [model_version, seed, replicate_index, agent_count_scale,
              override_d_prob_cost, override_d_in_know, override_d_precus, override_d_premar,
              override_d_com, override_d_man, override_d_emp,
              gov_subsidy_amount, gov_desire_weight_govfin, gov_desire_weight_govleg,
              scenario_topdown, scenario_bottomup, nb_topdown_hubs, bottomup_eager_share,
              nb_sme, sme_cycle_5pct, sme_cycle_10pct, sme_cycle_20pct, sme_cycle_35pct,
              sme_cycle_50pct, sme_cycle_60pct, sme_cycle_75pct, sme_cycle_80pct, sme_cycle_90pct,
              sme_cycle_95pct, sme_cycle_97pct, sme_cycle_99pct, sme_cycle_100pct, sme_finished_adopting,
              nb_large, large_cycle_5pct, large_cycle_10pct, large_cycle_20pct, large_cycle_35pct,
              large_cycle_50pct, large_cycle_60pct, large_cycle_75pct, large_cycle_80pct, large_cycle_90pct,
              large_cycle_95pct, large_cycle_97pct, large_cycle_99pct, large_cycle_100pct, large_finished_adopting,
              world_seed, scenario_label, gov_budget_per_org, gov_target,
              capacity_spread, desire_adopt_constant, lhs_set]
            to: group_milestone_path
            format: "csv"
            rewrite: false
            header: true;
    }

    reflex compute_social_pressure {
        // v2.32: the per-organisation work is in org's action count_social_links, called species
        // by species in the order of the old enterprise+enterprise_medium+business_small+startup_it
        // loop (see v2.32). Since v2.36 it only registers the links and, if switched on, draws them.
        ask enterprise parallel: false { do count_social_links; }
        ask enterprise_medium parallel: false { do count_social_links; }
        ask business_small parallel: false { do count_social_links; }
        ask startup_it parallel: false { do count_social_links; }
    }
	/*
	 * Option to export a csv file 
	 * currently will save a list of 
	 * how many agents have switched to PQS and the cycle when a change occured
	 * this can be adjusted and added to if needed
	 */

	/*
	 * Previously this reflex called save(...) to disk EVERY cycle, for EVERY simulation instance
	 * in a batch. With 50+ parallel simulations that's 50 file writes/cycle for hundreds of cycles —
	 * a needless I/O bottleneck, since the data (save_adopt) only needs to hit disk once.
	 * The in-memory bookkeeping stays every cycle (it's cheap); the save() call is now deferred
	 * to end_simulation, with an optional periodic flush (csv_flush_every) if you want intermediate
	 * checkpoints for very long runs.
	 */
	reflex save_result when: true {
			add cycle to:save_adopt;
			add finished_adopting to: save_adopt;
			if plot_data != finished_adopting {
				plot_data <- finished_adopting;
				last_adopt <- cycle;
			}
			if finished_adopting = organisations and save_once {
				add cycle to: save_adopt;
				add finished_adopting to: save_adopt;
				save_once <- 0;
			}
			add "\n" to: save_adopt;

			if (csv_flush_every > 0) and (cycle mod csv_flush_every = 0) {
				save (save_adopt) to: "results"+name+".csv" format:"csv";
			}
	}

	/*
	 * Shared batch/scenario logging reflex, following the known-working pattern: a single reflex
	 * defined here in `global` runs automatically for every simulation GAMA creates -- including
	 * every replicate spawned by a batch experiment -- so this doesn't need to be duplicated in
	 * each experiment below. Every scenario writes the SAME column schema (most columns
	 * just stay at their default value for scenarios that don't touch them), which makes combining/
	 * comparing CSVs across scenarios trivial later.
	 * FIX (v1.8): `int(self) = 0` did NOT reliably identify "the first" replicate in batch mode --
	 * confirmed by the header being completely absent from every batch CSV while the GUI run (a
	 * single simulation) wrote it correctly. Rather than guess at GAMA's internal batch-replicate
	 * numbering a second time, switched to a simpler, unconditionally-correct rule: every
	 * simulation writes its own header on its own first log event (cycle=0). This means a combined
	 * batch CSV will have one duplicate header row per replicate (e.g. 100 header rows for a
	 * repeat:100 experiment) -- harmless and trivial to filter (`df[df.seed != "seed"]` or
	 * equivalent) when the CSVs are read for analysis, and far safer than depending on unverified
	 * assumptions about simulation indexing.
	 */
	/*
	 * FIX (v2.4): corrected header mechanism, found via a second independent debugging trail on a
	 * different GAMA project that hit the identical problem. The earlier attempt (header: (int(self)
	 * = 0) combined with rewrite: false unconditionally) never had anything actually CREATE the
	 * file -- it only conditionally decided whether to prepend a header while always appending,
	 * which doesn't reliably work if the file doesn't exist yet when the first write happens. The
	 * documented pattern instead ties BOTH rewrite: and header: to the same condition: exactly one
	 * simulation (self index 0) does the real create/overwrite (with header), on its own very
	 * first log event (cycle=0) -- not every time it logs, or its own later writes at cycle=5,10...
	 * would wipe out everything accumulated since. Every other write, from every replicate
	 * including simulation 0's own subsequent ones, strictly appends without a header.
	 */
	/*
	 * FIX (v2.5): the v2.4 int(self)-based mechanism was checked against a real batch run and
	 * failed completely -- the resulting CSV had ZERO header rows anywhere. int(self) apparently
	 * never evaluates to 0 for any replicate in this project's specific GAMA setup (a version or
	 * configuration difference from the second source this pattern came from). This is the third
	 * distinct single-header mechanism tried (file_exists-based in v1.x, header-only int(self) in
	 * v1.8, tied rewrite+header int(self) in v2.4) and all three have failed in different ways.
	 * Reverting to the one mechanism actually PROVEN to work empirically: every simulation writes
	 * its own header unconditionally at cycle=0. This produces one duplicate header row per
	 * replicate in the combined CSV (harmless, trivially filtered: df[df.seed != "seed"]), but
	 * it reliably produces a header at all, which is what three "smarter" attempts couldn't do.
	 * Not chasing a fourth clever automated approach -- correctness over elegance here.
	 */
	/*
	 * FIX (v2.11): added replicate_index (int(self), GAMA's own deterministic index for this
	 * simulation within its batch) as a logged column. The within-batch drift investigation has
	 * been relying on inferred "creation order" from file row order (first-appearance of each
	 * seed), which is a reasonable proxy but not guaranteed accurate if writes ever interleave
	 * unexpectedly. int(self) is the real, authoritative value GAMA itself assigns -- logging it
	 * directly means any future drift-correction analysis (fit cycle ~ replicate_index within a
	 * single-combo launch, use the intercept) can use ground truth instead of an inferred proxy.
	 */
	/*
	 * DIAGNOSTIC ADDITION (v2.24): pre_mar, sum_outdegree, degree_of_market_pressure, and the two
	 * per-group adoption counts added to the periodic log specifically to investigate the
	 * Scenario 1G full-intervention SME/large reversal -- pre_mar is a single GLOBAL, shared
	 * signal (sum_outdegree/degree_of_market_pressure, not per-group), so the open question is
	 * WHICH group's early adopters drive that shared signal up faster, which this makes directly
	 * visible for the first time. Reuses the existing periodic logger rather than building a new
	 * mechanism -- the caveat on runs that continue after full adoption (see v2.12-ROOT-CAUSE) doesn't
	 * affect this specific use, since the diagnostic only needs the early-cycle portion of the
	 * log, well before any simulation reaches true completion.
	 */
	reflex log_trajectory when: cycle mod trajectory_log_interval = 0 {
		int replicate_index <- int(self);
		float current_pre_mar <- sum_outdegree/degree_of_market_pressure;	// pre_mar itself is a per-agent attribute
																			// (though numerically identical for everyone,
																			// since it's computed from these same two
																			// globals) -- recomputed here directly since
																			// a global reflex can't reference a species attribute.
		save [model_version, seed, replicate_index, cycle, agent_count_scale,
			  override_d_prob_cost, override_d_in_know, override_d_precus, override_d_premar,
			  override_d_com, override_d_man, override_d_emp,
			  gov_subsidy_amount, gov_desire_weight_govfin, gov_desire_weight_govleg,
			  scenario_topdown, scenario_bottomup, nb_topdown_hubs, bottomup_eager_share,
			  finished_adopting, organisations,
			  current_pre_mar, sum_outdegree, degree_of_market_pressure,
			  sme_finished_adopting, large_finished_adopting, nb_sme, nb_large,
			  world_seed, scenario_label]
			to: trajectory_output_path
			format: "csv"
			rewrite: false
			header: (cycle = 0);
	}

	/*
	 * S-CURVE DIFFUSION MILESTONES (v2.12), part 1: runs EVERY cycle (not gated by
	 * trajectory_log_interval like log_trajectory above) so each milestone's crossing cycle is
	 * captured exactly, not rounded to the nearest 5-cycle log point.
	 */
	reflex track_diffusion_milestones when: not milestones_fully_logged {
		if (cycle_5pct = -1) and (finished_adopting >= threshold_5pct) { cycle_5pct <- cycle; }
		if (cycle_10pct = -1) and (finished_adopting >= threshold_10pct) { cycle_10pct <- cycle; }
		if (cycle_20pct = -1) and (finished_adopting >= threshold_20pct) { cycle_20pct <- cycle; }
		if (cycle_35pct = -1) and (finished_adopting >= threshold_35pct) { cycle_35pct <- cycle; }
		if (cycle_50pct = -1) and (finished_adopting >= threshold_50pct) { cycle_50pct <- cycle; }
		if (cycle_60pct = -1) and (finished_adopting >= threshold_60pct) { cycle_60pct <- cycle; }
		if (cycle_75pct = -1) and (finished_adopting >= threshold_75pct) { cycle_75pct <- cycle; }
		if (cycle_80pct = -1) and (finished_adopting >= threshold_80pct) { cycle_80pct <- cycle; }
		if (cycle_90pct = -1) and (finished_adopting >= threshold_90pct) { cycle_90pct <- cycle; }
		if (cycle_95pct = -1) and (finished_adopting >= threshold_95pct) { cycle_95pct <- cycle; }
		if (cycle_97pct = -1) and (finished_adopting >= threshold_97pct) { cycle_97pct <- cycle; }
		if (cycle_99pct = -1) and (finished_adopting >= threshold_99pct) { cycle_99pct <- cycle; }
		if (cycle_100pct = -1) and (finished_adopting >= organisations) { cycle_100pct <- cycle; }
	}

	/*
	 * S-CURVE DIFFUSION MILESTONES (v2.12), part 2: writes ONE summary row per simulation, once,
	 * when the simulation actually ends (full adoption or the safety cap) -- not a per-cycle log
	 * like log_trajectory, since these values only change once each and a full row per cycle
	 * would be redundant. Output path is derived automatically from trajectory_output_path
	 * (swap the .csv suffix for _milestones.csv) rather than requiring every
	 * experiment to declare a second output path.
	 * header: true unconditionally, not header: (cycle=0) -- this reflex doesn't fire at cycle=0.
	 * Relies on the same GAMA behaviour already confirmed for log_trajectory: even though every
	 * simulation requests a header, GAMA only actually writes one when the target file doesn't
	 * already have content, so this reliably produces exactly one header despite the naive-looking
	 * unconditional request.
	 */
	reflex log_diffusion_milestones when: (not milestones_fully_logged)
		and ((finished_adopting >= organisations) or (cycle >= max_cycle_safety_cap - 1)) {
		milestones_fully_logged <- true;
		int replicate_index <- int(self);
		string milestone_path <- copy_between(trajectory_output_path, 0, length(trajectory_output_path) - 4)
			+ "_milestones.csv";
		save [model_version, seed, replicate_index, agent_count_scale,
			  override_d_prob_cost, override_d_in_know, override_d_precus, override_d_premar,
			  override_d_com, override_d_man, override_d_emp,
			  gov_subsidy_amount, gov_desire_weight_govfin, gov_desire_weight_govleg,
			  scenario_topdown, scenario_bottomup, nb_topdown_hubs, bottomup_eager_share,
			  cycle_5pct, cycle_10pct, cycle_20pct, cycle_35pct, cycle_50pct, cycle_60pct,
			  cycle_75pct, cycle_80pct, cycle_90pct, cycle_95pct, cycle_97pct, cycle_99pct,
			  cycle_100pct, finished_adopting, organisations]
			to: milestone_path
			format: "csv"
			rewrite: false
			header: true;
	}

    /*
     * INIT SNAPSHOT (v2.29, diagnostics only). One row per simulation at cycle 0 with the mean of
     * each initial attribute per group, written to trajectory_output_path with .csv swapped for
     * _init.csv. Used to test whether initial draws already cluster by experiment launch. Reads
     * values only and draws no random numbers, so enabling it does not change any run.
     */
    reflex write_init_snapshot when: log_init_snapshot and (cycle = 0) {
        int replicate_index <- int(self);
        list<org> sme_orgs <- business_small+startup_it;
        list<org> large_orgs <- enterprise+enterprise_medium;
        int n_sme <- length(sme_orgs);
        int n_large <- length(large_orgs);
        // v2.32: sums collected by each organisation (org action add_to_snapshot), no each.<attr>
        snap_sum <- [];
        snap_sum["in_res_sme"] <- 0.0;
        snap_sum["in_res_large"] <- 0.0;
        snap_sum["cost_sme"] <- 0.0;
        snap_sum["cost_large"] <- 0.0;
        snap_sum["pre_cus_sme"] <- 0.0;
        snap_sum["pre_cus_large"] <- 0.0;
        snap_sum["emp_sme"] <- 0.0;
        snap_sum["emp_large"] <- 0.0;
        snap_sum["man_sme"] <- 0.0;
        snap_sum["man_large"] <- 0.0;
        snap_sum["in_know_sme"] <- 0.0;
        snap_sum["in_know_large"] <- 0.0;
        snap_sum["gov_fin_sme"] <- 0.0;
        snap_sum["gov_fin_large"] <- 0.0;
        snap_sum["gov_leg_sme"] <- 0.0;
        snap_sum["gov_leg_large"] <- 0.0;
        snap_sum["ra_sme"] <- 0.0;
        snap_sum["ra_large"] <- 0.0;
        snap_sum["inertia_sme"] <- 0.0;
        snap_sum["inertia_large"] <- 0.0;
        ask business_small parallel: false { do add_to_snapshot(grp: "sme"); }
        ask startup_it parallel: false { do add_to_snapshot(grp: "sme"); }
        ask enterprise parallel: false { do add_to_snapshot(grp: "large"); }
        ask enterprise_medium parallel: false { do add_to_snapshot(grp: "large"); }
        float in_res_sme <- snap_sum["in_res_sme"] / n_sme;
        float in_res_large <- snap_sum["in_res_large"] / n_large;
        float cost_sme <- snap_sum["cost_sme"] / n_sme;
        float cost_large <- snap_sum["cost_large"] / n_large;
        float pre_cus_sme <- snap_sum["pre_cus_sme"] / n_sme;
        float pre_cus_large <- snap_sum["pre_cus_large"] / n_large;
        float emp_sme <- snap_sum["emp_sme"] / n_sme;
        float emp_large <- snap_sum["emp_large"] / n_large;
        float man_sme <- snap_sum["man_sme"] / n_sme;
        float man_large <- snap_sum["man_large"] / n_large;
        float in_know_sme <- snap_sum["in_know_sme"] / n_sme;
        float in_know_large <- snap_sum["in_know_large"] / n_large;
        float gov_fin_sme <- snap_sum["gov_fin_sme"] / n_sme;
        float gov_fin_large <- snap_sum["gov_fin_large"] / n_large;
        float gov_leg_sme <- snap_sum["gov_leg_sme"] / n_sme;
        float gov_leg_large <- snap_sum["gov_leg_large"] / n_large;
        float ra_sme <- snap_sum["ra_sme"] / n_sme;
        float ra_large <- snap_sum["ra_large"] / n_large;
        float inertia_sme <- snap_sum["inertia_sme"] / n_sme;
        float inertia_large <- snap_sum["inertia_large"] / n_large;
        string init_path <- copy_between(trajectory_output_path, 0, length(trajectory_output_path) - 4)
            + "_init.csv";
        save [model_version, seed, replicate_index, world_seed, scenario_label, n_sme, n_large,
              in_res_sme, in_res_large, cost_sme, cost_large, pre_cus_sme, pre_cus_large, emp_sme, emp_large, man_sme, man_large, in_know_sme, in_know_large, gov_fin_sme, gov_fin_large, gov_leg_sme, gov_leg_large, ra_sme, ra_large, inertia_sme, inertia_large]
            to: init_path
            format: "csv"
            rewrite: false
            header: true;
    }

	/*
	 * FINE-GRAINED (1%) DIFFUSION CURVE (v2.16), part 1: runs every cycle, records the exact
	 * cycle each of the 101 thresholds (0% through 100%) is first crossed. Only meaningfully
	 * different from track_diffusion_milestones above in resolution -- same write-once-per-
	 * threshold logic, applied to every integer percentage instead of 13 checkpoints.
	 */
	reflex track_fine_curve when: not fine_curve_fully_logged {
		loop i from: 0 to: 100 {
			if (fine_cycle_at_pct[i] = -1) and (finished_adopting >= pct_thresholds[i]) {
				put cycle at: i in: fine_cycle_at_pct;
			}
		}
	}

    /* v2.33: organisation-level diagnostics (see v2.33); reads values only, no random draws. */
    reflex log_orgs_init when: log_org_detail and (cycle = 0) {
        ask enterprise parallel: false { do log_org_row(kind: "init"); }
        ask enterprise_medium parallel: false { do log_org_row(kind: "init"); }
        ask business_small parallel: false { do log_org_row(kind: "init"); }
        ask startup_it parallel: false { do log_org_row(kind: "init"); }
    }
    reflex log_holdouts when: log_org_detail and (cycle >= 100) and (cycle mod 50 = 0)
        and (finished_adopting < organisations) {
        ask enterprise parallel: false { if status != 8 { do log_org_row(kind: "holdout"); } }
        ask enterprise_medium parallel: false { if status != 8 { do log_org_row(kind: "holdout"); } }
        ask business_small parallel: false { if status != 8 { do log_org_row(kind: "holdout"); } }
        ask startup_it parallel: false { if status != 8 { do log_org_row(kind: "holdout"); } }
    }
    reflex log_orgs_end when: log_org_detail and (not org_end_logged)
        and ((finished_adopting >= organisations) or (cycle >= max_cycle_safety_cap - 1)) {
        org_end_logged <- true;
        ask enterprise parallel: false { do log_org_row(kind: "end"); }
        ask enterprise_medium parallel: false { do log_org_row(kind: "end"); }
        ask business_small parallel: false { do log_org_row(kind: "end"); }
        ask startup_it parallel: false { do log_org_row(kind: "end"); }
    }

	/*
	 * FINE-GRAINED (1%) DIFFUSION CURVE (v2.16), part 2: writes ONE row per simulation with all
	 * 101 crossing-cycles as a single list-valued cell (GAMA serialises a list to one CSV field,
	 * e.g. "[0,0,2,2,...]") rather than 101 separate columns, for conciseness -- parse with a
	 * standard list/array literal reader (e.g. Python's ast.literal_eval) when analysing.
	 * Same derived-path pattern as the other loggers: trajectory_output_path with .csv swapped
	 * for _finecurve.csv.
	 */
	reflex log_fine_curve when: (not fine_curve_fully_logged)
		and ((finished_adopting >= organisations) or (cycle >= max_cycle_safety_cap - 1)) {
		fine_curve_fully_logged <- true;
		int replicate_index <- int(self);
		string fine_curve_path <- copy_between(trajectory_output_path, 0, length(trajectory_output_path) - 4)
			+ "_finecurve.csv";
		save [model_version, seed, replicate_index, agent_count_scale, organisations, fine_cycle_at_pct]
			to: fine_curve_path
			format: "csv"
			rewrite: false
			header: true;
	}
	
  	/*
  	 * Simulation ends when all agents have switched to PQS
  	 * Runs are stochastic but end, because "funds" keeps growing in the calculation of the probability to adopt.
  	 * Once it is big enough the financial term is at its maximum and the agent keeps redrawing until it adopts
  	 */ 
  //	reflex end_simulation when: adopt_status + adopt_status_enterprise + adopt_status_enterprise_medium + adopt_status_business_small + adopt_status_startup_it = organisations{
  //  	reflex end_simulation when: finished_adopting = organisations{
  	/*
  	 * FIX (v2.4): `do pause;` is a GUI-scoped control statement -- in GAMA it pauses the
  	 * EXPERIMENT's scheduler, not just the individual simulation that calls it. Inside a batch
  	 * with many replicates managed under one experiment, this very likely explains the exact
  	 * symptom observed: the whole batch halting the moment any single replicate hit cycle=210,
  	 * with slower-progressing siblings cut off mid-run rather than each replicate stopping
  	 * independently on its own condition. Removed entirely -- it was never actually needed here;
  	 * the reflex's own `when:` condition already gates when this block runs.
  	 * Also: the hardcoded 210 is replaced by max_cycle_safety_cap (see top of globals) -- per the
  	 * author's own point, since funds grows without bound each simulation is designed to eventually
  	 * converge to full adoption deterministically-ish (modulo the model's own internal randomness),
  	 * so 210 was never a real modeling constant, just a leftover workaround from the old broken
  	 * batch setup. The new cap is set high enough that it should not be reached in practice --
  	 * it exists only as a runaway-guard, not a functional limit.
  	 */
    	reflex end_simulation when: cycle=max_cycle_safety_cap{	
        if not is_batch { save (save_adopt) to: "results"+name+".csv" format:"csv"; }	// v2.34: GUI runs only
        ask enterprise+enterprise_medium+business_small+startup_it parallel: false {
        //	write name;
        //	write "-- stopped inertia at cycle: " + save_cycle_idle;
        //	write "-- adopted at cycle: " + save_cycle_adopt;
    	}
    }
}  
 // drawing dots for the agents
species dot {
    aspect geom {
	draw shape color: #gray;
    }
}

/*
 * 	little workaround to not deal with "get" information from each agent and saving them in multiple lists or making a matrix based on the information
 *	instead the market will look up the information itself and based on it's finding add a value to the adopting_status list
 *	(not used for market pressure any more: since v2.7 recompute_population_aggregates does this, and pre_mar uses its result)
 *	the agents can then use that information for market pressure in a simplified way of looking at the sum of the list which is adopt_status 
 *  if needed the market can be drawn into the simulation to physically see it but since it's intented as a helping construct it's left out
 */

 
species market control:simple_bdi{
    point target;
   	float view_dist<-10000000000.0;

    // NOTE: the two `org where each.type_org = 0` perceive blocks that used to live here tracked the
    // base `org` species, which is never instantiated now (see global init) -- removed as dead code.
    // adopting_status / adopt_status (generic, type_org=0) are left declared for backward-compat with
    // any external scripts reading the CSV columns, but will now simply stay empty/zero.
    
    perceive target: enterprise where (each.status = 8 and each.type_org = 1) in: view_dist parallel: false {
		if length(adopting_status_enterprise) >=  nb_enterprise {
			adopting_status_enterprise <- [];
		}
		add 1 to: adopting_status_enterprise;
		adopt_status_enterprise <- sum(adopting_status_enterprise);
    }
    perceive target: enterprise where (each.status != 8 and each.type_org = 1) in: view_dist parallel: false {
		if length(adopting_status_enterprise) >=  nb_enterprise {
			adopting_status_enterprise <- [];
		}
		add 0 to: adopting_status_enterprise;
		adopt_status_enterprise <- sum(adopting_status_enterprise);
    }

    perceive target: enterprise_medium where (each.status = 8 and each.type_org = 2) in: view_dist parallel: false {
		if length (adopting_status_enterprise_medium) >=  nb_enterprise_medium {

			adopting_status_enterprise_medium <- [];
		}
		add 1 to: adopting_status_enterprise_medium;
		adopt_status_enterprise_medium <- sum(adopting_status_enterprise_medium);
    }
    perceive target: enterprise_medium where (each.status != 8 and each.type_org = 2) in: view_dist parallel: false {
		if length (adopting_status_enterprise_medium) >=  nb_enterprise_medium {
			adopting_status_enterprise_medium <- [];
		}
		add 0 to: adopting_status_enterprise_medium;
		adopt_status_enterprise_medium <- sum(adopting_status_enterprise_medium);
    }
  
    perceive target: business_small where (each.status = 8 and each.type_org = 3) in: view_dist parallel: false {
		if length (adopting_status_business_small) >=  nb_business_small {

			adopting_status_business_small <- [];
		}
		add 1 to: adopting_status_business_small;
		adopt_status_business_small <- sum(adopting_status_business_small);
    }
    perceive target: business_small where (each.status != 8 and each.type_org = 3) in: view_dist parallel: false {
		if length (adopting_status_business_small) >=  nb_business_small {
			adopting_status_business_small <- [];
		}
		add 0 to: adopting_status_business_small;
		adopt_status_business_small <- sum(adopting_status_business_small);
    }
    
      perceive target: startup_it where (each.status = 8 and each.type_org = 4) in: view_dist parallel: false {
		if length (adopting_status_startup_it) >=  nb_startup_it {

			adopting_status_startup_it <- [];
		}
		add 1 to: adopting_status_startup_it;
		adopt_status_startup_it <- sum(adopting_status_startup_it);
    }
    perceive target: startup_it where (each.status != 8 and each.type_org = 4) in: view_dist parallel: false {
		if length (adopting_status_startup_it) >=  nb_startup_it {
			adopting_status_startup_it <- [];
		}
		add 0 to: adopting_status_startup_it;
		adopt_status_startup_it <- sum(adopting_status_startup_it);	// FIX: was overwriting adopt_status_business_small (copy-paste bug)
    }    
    
    aspect default {	
    //  draw square(10) color: #black ;
    }
}

/*
 * org will be the default agent with all internal variables as discribed in the paper
 * for further simulation with specified values and different org sizes a inheritence contruct will be used 
 * children will get all functionality and values can then be individuelly specified 
 * 
 */


species org control:simple_bdi {
    
    //enables internal probabilistic choice functionality, instead of decision making based on strength values (switched off, see below)
    /*
     * FIX (v1.9), root cause confirmed by reading GAMA's own SimpleBdiArchitecture.java source:
     * every cycle, executePlans calls selectObligationWithHighestPriority BEFORE
     * selectDesireWithHighestPriority. When probabilistic_choice is true, that method builds its
     * candidate list by matching current mental states against DECLARED NORMS ONLY -- and this
     * model declares zero norms anywhere. That candidate list is therefore always empty, yet the
     * engine unconditionally feeds it to Random.opRndChoice, which throws "Distribution elements
     * should not be all equal to 0" on an empty/degenerate distribution in the GAMA build this
     * project targets (confirmed version-specific: the current gama-platform/gama dev branch
     * handles this gracefully instead, returning -1 silently -- so this is an engine edge case,
     * not a mistake in this model's own formulas). This explains why it hit "2 of 30 agents" --
     * the exception halts the simulation step the moment it fires, so only the first agent or two
     * GAMA happens to process before the crash ever get reported; every agent is equally exposed.
     * MUST stay false: this flag is read by the engine for BOTH obligation-selection (the
     * crash-prone path) and desire-selection, so it can't be restored without reintroducing the
     * crash, regardless of how desires get added in plan bodies.
     * UPDATE (v2.0): the weighted-random decision-making this flag used to provide for
     * improve_odds (and, for consistency, check_inertia/idling) is no longer lost -- it's now
     * implemented explicitly via rnd_choice() in those plans instead of delegated to this engine
     * mechanism. Behaviour is preserved; only the implementation moved.
     */
    bool probabilistic_choice <- false;
 
 	/*
 	 * relevant adjustment values for all agents per simulation 
 	 * most of these are overridden by the child species 
 	 * for random run -> rnd(-1.0, 1.0) / rnd(0.0, 1.0)	 can be used 
 	 */
 
 	float inertia <- starting_inertia;								// some Number R+ -- was hardcoded 0.0, see starting_inertia above
 	float inertia_u <- rnd(0.0, 1.0);								// v2.30: always drawn, so every scenario consumes the same random numbers
 
 	float emp;														// value assigned in the child species based on organisation status
	float man; 														// value assigned in the child species based on organisation status
 
 	float liking <- rnd(-1.0, 1.0); float dominance <- rnd(-1.0, 1.0); float solidarity <- rnd(0.0, 1.0); float familiarity <- rnd(0.0, 1.0); float trust <- rnd(-1.0, 1.0);
	float com <- (liking+dominance+solidarity+familiarity+trust)/5;	//social link strength
 
 	float gov_fin;													// value assigned in the child species based on organisation status
  	float gov_leg; 													// value assigned in the child species based on organisation status
   	float pre_cus;													// value assigned in the child species based on organisation status
 	float pre_mar <- sum_outdegree/degree_of_market_pressure;  		// updated with this formula in each plan it is needed  		pre_mar <- adopt_status / organisations; write "pressure market : " + pre_mar;	
	// CONTRIBUTION beyond the paper: Eq.7 in the concept/realising papers defines pre_mar as a plain
	// ratio of adopters to total agents -- an undifferentiated "how many have adopted" signal that
	// doesn't distinguish a big enterprise adopting from a small startup adopting. This implementation
	// instead weights it by cumulative social-link outdegree of adopted agents, so market pressure
	// scales with how *connected/influential* the adopters are, not just their count -- a genuine
	// refinement of the concept paper. Since v2.36 the denominator is the number of all directed links,
	// N(N-1), and the outdegree is fixed at initialisation (Eq. 6 of the article).
  	float pressure <- pre_mar + pre_cus + gov_leg + gov_fin + com;  // diagnostic aggregate only (all factors incl. com) --
  																	// NOT used for in_res growth or desire_adopt below anymore;
  																	// those now use the individually-weighted terms per Eq.33/34/38.

   	// FIX: previously self-referential (`in_know <- in_know + emp + man`), which read the float's
   	// own uninitialised default of 0.0 for any org created without a child-species override.
   	float in_know <- rnd(0.0, 1.0) + emp + man;						// company knowledge + human factors, per Eq.1/comment intent
   	// FIX (Eq.34): resource growth uses premar+precus+govleg+govfin -- NOT com. Previously self-referential
   	// (`in_res <- in_res+(in_res*pressure)`, reading 0.0) AND wrongly included `com` via the collapsed `pressure`.
   	float in_res <- rnd(0.0, 1.0) * (1 + pre_mar + pre_cus + gov_leg + gov_fin);
 	// FIX: previously self-referential (`cost <- cost + emp/2 + man/2`, reading 0.0).
 	float cost <- rnd(0.0, 1.0) + emp/2 + man/2;						// value assigned in the child species based on organisation status
 	float ra;			 											// value assigned in the child species based on organisation status 


	float funds <- (in_res + ra * int(cycle/12) + fin_matching); 	// Eq.35 -- now includes fin_matching (previously missing entirely)
  	float prob_cost <- 1/(1+exp(-2.75*(funds-cost)));	
 
  	float desire_adopt <- 0.0;					 					// (0-1)
		
	int type_org <- 0;  											// value assigned in the child species based on organisation status 0: default (parent agent)  1: Enterprise 2: Medium-Enterprise 3: Small business 4: Startup with IT Background  	  
	
	
	/*
	 * programming specific variables
	 * 
	 */
	float intitial_in_know <- in_know;								
	float initial_cost <- cost;
	int last_status <- 0; 											// buffer variable to save the status of the previous cycle
	int status <- 0;												// 0 inertia phase, 1 idle, 3 improving (or waiting after it), 4 just improved, 8 adopted

	//float av <- 0.0; 												// will not be needed in a programming point of view, since gama provides an internal variable "cycle" that does exactly what is needed of av						
	
   	float last_pressure <- pressure;								// buffer variable to save the pressure value of the previous cycle
   	float in_res_base <- -1.0;										// v2.34: resources before pressure scaling, set at the first update
    int outdegree <- 0;												// influence weight, set once at initialisation by set_static_outdegree (v2.36)
    list<agent> counted_links <- [];									// tracks destinations already accounted for in compute_social_pressure (avoids O(n) rescans of the global link population)

    /*
     * v2.32: body of the global reflex compute_social_pressure, moved here unchanged except that
     * tempOrg.<attribute> became the organisation's own <attribute> and tempOrg became myself in
     * the visualisation block. Called once per organisation per cycle from that reflex.
     */
    action count_social_links {
        int outdegree_bound <- organisations/3;
        rgb link_color <- #red;
        if type_org = 1 {
            outdegree_bound <- organisations;
            link_color <- #black;
        } else if type_org = 2 {
            outdegree_bound <- organisations/2;
            link_color <- #blue;
        } else if type_org = 3 {
            outdegree_bound <- organisations/4;
            link_color <- #green;
        }
        loop tempDestination over: social_link_base {
            if (tempDestination != nil) and not (counted_links contains tempDestination.agent) {
                counted_links <- counted_links + tempDestination.agent;
                bool counted <- true;		// v2.36: outdegree is set once at initialisation (set_static_outdegree); nothing is drawn here
                if enable_link_visualization {
                    rgb drawn_color <- rgb(rgb(0,0,0),0);
                    if counted {
                        drawn_color <- link_color;
                    }
                    create socialLinkRepresentation number: 1 {
                        origin <- myself;
                        destination <- tempDestination.agent;
                        my_color <- drawn_color;
                    }
                }
            }
        }
    }

    /*
     * v2.36: static network weight (v2.36 note (1)). The liking of a link is the mean of the two
     * organisations' trust; the link counts if that liking is positive, up to the type's bound.
     * Reads only the global lists filled at initialisation; draws no random numbers.
     */
    action set_static_outdegree {
        int outdegree_bound <- organisations/3;
        if type_org = 1 {
            outdegree_bound <- organisations;
        } else if type_org = 2 {
            outdegree_bound <- organisations/2;
        } else if type_org = 3 {
            outdegree_bound <- organisations/4;
        }
        int n_pos <- 0;
        loop i from: 0 to: length(net_trust) - 1 {
            if (net_agents[i] != self) and ((trust + net_trust[i]) / 2.0 > 0.0) {
                n_pos <- n_pos + 1;
            }
        }
        outdegree <- min([n_pos, outdegree_bound]);
    }

    /* v2.33: organisation-level diagnostic rows (log_org_detail). */
    action log_org_row (string kind) {
        string base_path <- copy_between(trajectory_output_path, 0, length(trajectory_output_path) - 4);
        int run_index <- int(world) + run_index_offset;
        if kind = "init" {
            save [model_version, seed, run_index, world_seed, scenario_label, name, type_org,
                  inertia, inertia_u, intitial_in_know, in_know, initial_cost, cost, emp, man,
                  pre_cus, pre_mar, gov_fin, gov_leg, ra, fin_matching, in_res, funds, com, desire_adopt]
                to: base_path + "_orgs_init.csv" format: "csv" rewrite: false header: true;
        } else if kind = "end" {
            save [model_version, seed, run_index, world_seed, scenario_label, name, type_org, cycle,
                  status, save_cycle_adopt, outdegree, length(counted_links), inertia, last_inertia_reduction,
                  desire_adopt, funds, cost, in_know]
                to: base_path + "_orgs_end.csv" format: "csv" rewrite: false header: true;
        } else {
            save [model_version, seed, run_index, world_seed, scenario_label, name, type_org, cycle,
                  status, inertia, last_inertia_reduction, emp, man, in_know, funds, pre_cus, pre_mar,
                  desire_adopt, cost]
                to: base_path + "_holdouts.csv" format: "csv" rewrite: false header: true;
        }
    }

    /* v2.32: adds this organisation's starting values to the global sums of write_init_snapshot. */
    action add_to_snapshot (string grp) {
        snap_sum["in_res_" + grp] <- snap_sum["in_res_" + grp] + in_res;
        snap_sum["cost_" + grp] <- snap_sum["cost_" + grp] + cost;
        snap_sum["pre_cus_" + grp] <- snap_sum["pre_cus_" + grp] + pre_cus;
        snap_sum["emp_" + grp] <- snap_sum["emp_" + grp] + emp;
        snap_sum["man_" + grp] <- snap_sum["man_" + grp] + man;
        snap_sum["in_know_" + grp] <- snap_sum["in_know_" + grp] + in_know;
        snap_sum["gov_fin_" + grp] <- snap_sum["gov_fin_" + grp] + gov_fin;
        snap_sum["gov_leg_" + grp] <- snap_sum["gov_leg_" + grp] + gov_leg;
        snap_sum["ra_" + grp] <- snap_sum["ra_" + grp] + ra;
        snap_sum["inertia_" + grp] <- snap_sum["inertia_" + grp] + inertia;
    }
    
    int save_cycle_idle <- 0;										// save parameters
    int save_cycle_adopt <- 0;
    float last_inertia_reduction <- 0.0;		// v2.33: copy of the plan-local inertia_reduction, for logging
    
    //weights for further simulation research
	// NOTE: previously "inert_pressure"/"d_pressure" collapsed pre_cus+pre_mar+gov_leg+gov_fin+com into a
	// single shared weight (and inert_pressure had NO default, silently defaulting to 0.0 -- a bug).
	// The paper's own Eq.33 (inertia) and Eq.38 (desire_adopt) weight each factor independently --
	// restored here so gov_fin/gov_leg (and everything else) can be tuned separately, which Scenario 3
	// (governmental influence) actually requires to be meaningful.
	float inert_emp <- 1.0; float inert_man <- 1.0;
	float inert_in_know <- 1.0; float inert_funds <- 1.0;
	float inert_precus <- 1.0; float inert_premar <- 1.0;

	float d_prob_cost <- 1.0; float d_in_know <- 1.0;
	float d_precus <- 1.0; float d_premar <- 1.0; float d_com <- 1.0;
	float d_govleg <- 1.0; float d_govfin <- 1.0;
	float d_man <- 1.0; float d_emp <- 1.0;

	float fin_matching <- 0.0;		// [0,1] Eq.35 -- direct government/matching funds added to `funds`.
									// 0 by default (no matching); Scenario 3 sets this per-agent instead
									// of crudely scaling gov_fin/gov_leg.
    
    /*
     * icon imports, color assignment 
     * icon source: www.flaticon.com
     */ 
     
    float view_dist<-1000000.0;
    rgb my_color<- #green; //rnd_color(255);
    image_file my_icon <- red_lock; 
    image_file green_lock <- image_file("../includes/Icons/padlock_green.png");
    image_file red_lock <- image_file("../includes/Icons/padlock_red.png");
    image_file purple_lock <- image_file("../includes/Icons/padlock_purple.png");
	image_file improvement <- image_file("../includes/Icons/improvement.png");   
	image_file improvement_know <- image_file("../includes/Icons/open-book.png");  	
	image_file improvement_man <- image_file("../includes/Icons/management.png");  	
	image_file improvement_emp <- image_file("../includes/Icons/team.png");  	
	image_file waiting <- image_file("../includes/Icons/time-left.png");  		
	 
    point target;
	
	// enables integrated social link functionality
    bool use_social_architecture <- true;
    
    /*
     * starting each simulation with the desire to get out of the inertia phase
     */
    
    init {
   		/*
   		 * RANDOM STARTING INERTIA (v2.21). A single FIXED starting_inertia shared by every agent
   		 * (Scenario 1D) delayed the population's synchronised first-decision wave but did not
   		 * spread it out -- every curve still showed the same sharp jump, just later. Per-agent
   		 * random variation is the more direct test of genuine staggering: each agent draws its
   		 * own starting inertia independently from [0, starting_inertia], so different agents
   		 * cross their own (different) thresholds at genuinely different cycles, rather than a
   		 * shared threshold being crossed collectively at roughly the same later moment.
   		 * TYPE-DIFFERENTIATED VARIANT (v2.22): when differentiate_inertia_by_type is also true,
   		 * large organisations (type_org 1/2) and SMEs (type_org 3/4) draw from separate ranges
   		 * (starting_inertia_large / starting_inertia_sme) instead of the single shared bound --
   		 * see the declaration comment above for why both directions are tested rather than one
   		 * assumed.
   		 */
   		if randomize_starting_inertia {
   			if differentiate_inertia_by_type {
   				if type_org <= 2 {
   					inertia <- inertia_u * starting_inertia_large;
   				} else {
   					inertia <- inertia_u * starting_inertia_sme;
   				}
   			} else {
   				inertia <- inertia_u * starting_inertia;
   			}
   		}
   	
        /*
         * FIX (pre-existing bug in the original model, unrelated to the rework): this call had
         * no explicit `strength:`, which GAMA defaults to 0.0. At cycle 0 this is the ONLY desire
         * an agent holds, so SimpleBdiArchitecture's weighted random tie-break among mental states
         * at the "highest priority" ends up choosing from a single 0.0-weighted option -- which
         * throws "Distribution elements should not be all equal to 0" (RuntimeException from
         * gama.gaml.operators.Random.opRndChoice). Every other add_desire call in this model
         * specifies strength explicitly; this one just never did. Only surfaced now because the
         * old fake "batch" never ran enough distinct seeds to hit it -- a real batch of hundreds
         * does, reliably.
         */
        do add_desire(predicate: overcome_inertia, strength: 1.0);
    }
    
    /*
     * social link
     * making a connection to all other agents and coloring them for the graph
     *  
     */ 
    
    perceive target: enterprise+enterprise_medium+business_small+startup_it in: view_dist parallel: false {
        /*
         * NOTE (v2.36): this colour-based liking no longer enters the model. Up to v2.35 it decided
         * which links counted towards the outdegree; now set_static_outdegree uses trust instead.
         * The block is kept so that the social links are still created.
         * FIX (v2.5): `point(my_color.red, ...) distance_to point(...)` intermittently threw
         * ClassCastException (Integer cannot be cast to IExpression) -- failed on one run, then
         * worked identically on a retry with unchanged code, which points to an engine-level
         * casting quirk specific to constructing point() from rgb .red/.green/.blue int
         * accessors combined with distance_to, rather than anything wrong with this model's own
         * logic. Rewritten as plain Euclidean-distance arithmetic instead, avoiding point()/
         * distance_to entirely for this purpose -- same formula, same result, sidesteps whatever
         * internal casting path was flaky. Explicit float() casts on each channel remove any
         * remaining ambiguity about int-vs-float handling.
         */
        float color_distance <- sqrt((float(my_color.red) - float(myself.my_color.red))^2
            + (float(my_color.green) - float(myself.my_color.green))^2
            + (float(my_color.blue) - float(myself.my_color.blue))^2);
        socialize liking: 1 - color_distance / 255;
    }
    
    rule belief: adopt new_desire: adopt strength: desire_adopt;
    rule belief: idle new_desire: idle strength: 1-desire_adopt;
    
    /*
     * inertia as described will be used to simulate the ramp up process of an organisation
     * this usually includes setting aside funding, reassigning personal to a new team or however the organisation is structered
     * market pressure will be considered since seeing competition adopt new technology or starting to cater to a growing market can incite increasing willingness to start as well
     * inertia will not be growing thus if the sum would be negative nothing happens until the growing values exceed negative ones and lead to a decrease in inertia
     * once inertia is overcome the agent chooses how to proceed 
     */
    
    plan check_inertia intention: overcome_inertia {

			// update knowledge
			in_know <- intitial_in_know + man + emp;
			if in_know < 0 {
				in_know <- intitial_in_know;
			}
			// update pressure and funds
			pre_mar <- sum_outdegree/degree_of_market_pressure;	
			// diagnostic aggregate only (kept for the negative-gov dampening behaviour + display);
			// NOT used directly in in_res/desire_adopt/inertia below anymore -- those use the raw,
			// independently-weighted terms per Eq.33/34/38.
			if gov_leg < 0 or gov_fin < 0 {
				pressure <- (pre_mar + pre_cus + gov_leg/2 + gov_fin/2 + com)/5;					
			}else {
				pressure <- (pre_mar + pre_cus + gov_leg + gov_fin + com)/5;					
			}	
			if pressure < 0 {
				pressure <- 0.0;
			}
			// Eq.34: in_res growth from premar+precus+govleg+govfin (no com). FIX: previously reused the
			// collapsed `pressure` (which wrongly folds in com) for both add and remove -- same bug either
			// way, but now consistent with the paper's Eq.34 scope.
			float market_growth_terms <- pre_mar + pre_cus + gov_leg + gov_fin;
			// v2.34: in_res = base resources x (1 + current terms), see v2.34 note (1).
			if in_res_base < 0 { in_res_base <- in_res; }
			last_pressure <- market_growth_terms;
			in_res <- in_res_base * max([0.0, 1 + market_growth_terms]);
			// update funds and costs
			funds <- (in_res + ra * int(cycle/12) + fin_matching);	// Eq.35, now includes fin_matching
			if man < 0 and emp < 0 {
				cost <- initial_cost + (-1*( man/2 + emp/2)); 
			}else if man < 0 and emp > 0 {
				cost <- initial_cost + (-1*( man/2) + emp/2);  
			}else if man > 0 and emp < 0 {
				cost <- initial_cost + (-1*( emp/2) + man/2); 				
			}else {
				cost <- initial_cost + man/2 + emp/2; 				
			}
					
			// update probabilities

      	 	prob_cost <- 1/(1+exp(-2.75*(funds-cost)));
      	 	// Eq.38: every factor weighted independently (was previously collapsed into d_pressure*pressure,
      	 	// which meant gov_fin/gov_leg could not be tuned separately from pre_cus/pre_mar/com).
      	 	// Constant: desire_adopt_constant (default 3.0; 1.5 in the concept paper).
      	 	desire_adopt <- 1/(1+exp(-(d_prob_cost*prob_cost + d_precus*pre_cus + d_premar*pre_mar
      	 		+ d_com*com + d_govleg*gov_leg + d_govfin*gov_fin + d_man*man + d_emp*emp
      	 		+ d_in_know*in_know - desire_adopt_constant)));
      	 	 			
 			// Eq.33: inertia reduced by independently-weighted emp/man/in_know/funds/precus/premar
 			// (was previously missing emp/man entirely, and using collapsed inert_pressure).
 			float inertia_reduction <- inert_emp*emp + inert_man*man + inert_in_know*in_know
 				+ inert_funds*funds + inert_precus*pre_cus + inert_premar*pre_mar;
 			last_inertia_reduction <- inertia_reduction;
			if inertia_reduction > 0  {  
      			inertia <- inertia - inertia_reduction;      			
      		}
      		if inertia <= 0 {
      			do remove_intention(overcome_inertia, true);
      			do remove_desire(overcome_inertia);
      			/*
      			 * FIX (v2.0): explicit weighted-random pick via rnd_choice, instead of adding all three
      			 * desires and relying on the architecture's own probabilistic_choice mechanism -- which
      			 * is what triggers the crash fixed in v1.9 by routing through selectObligationWithHighestPriority.
      			 * probabilistic_choice stays false (avoids the crash structurally), but the stochastic,
      			 * probability-weighted decision-making this model wants for human-behaviour realism is
      			 * fully preserved here -- just made explicit and auditable rather than delegated to
      			 * engine internals. Weights don't need to be pre-normalized; rnd_choice normalizes by
      			 * their sum internally.
      			 * FIX (v2.1): desire_adopt is mathematically always strictly in (0,1) (it's a sigmoid
      			 * output), so this trio shouldn't need the same floor improve_odds needed -- but after
      			 * finding that improve_odds' "shouldn't go negative" assumption broke in practice from
      			 * float saturation over many cycles, adding the same small floor here too rather than
      			 * assuming this one is safe by construction.
      			 */
      			float adopt_w <- max(0.001, desire_adopt);
      			float other_w <- max(0.001, 1-desire_adopt);
      			string chosen_intention <- rnd_choice(["adopt"::adopt_w,
      				"check_improvements"::other_w, "idle"::other_w]);
      			if chosen_intention = "adopt" {
      				do add_desire(predicate:adopt, strength: desire_adopt);
      			} else if chosen_intention = "check_improvements" {
      				do add_desire(predicate:check_improvements, strength: 1-desire_adopt);
      			} else {
      				do add_desire(predicate:idle, strength: 1-desire_adopt);
      			}
					my_color <- #blue;
					save_cycle_idle <- cycle +1;
      		}	
    } 
    
    /*
     * Once the Agents switches to PQS 
     * all graphical values will be adjusted
     * from the next cycle on the agent's outdegree counts in the market pressure on all others (recompute_population_aggregates)
     * the cycle when the agent switched will be saved in cycle + 1 because cycle starts at 0
     * 
     */
    
    plan adopting intention: adopt {
			my_icon <- green_lock;
       		my_color <- #red;
       		status <- 8;
       		if last_status != status {
       			last_status <- status;
       			// sum_outdegree and finished_adopting no longer accumulated here -- both
       			// recomputed fresh each cycle in recompute_population_aggregates (v2.7 fix).
     			save_cycle_adopt <- cycle +1;
       		}

       } 
    /*
     * Idling will first check if the agent has done an improvement earlier, if yes the agent has to wait for 1 cycle (v2.25) 
     * it then updates market pressure, funds, cost, and desire to adopt
     * based on the new desire to adopt the agent will choose how to continue based on the available plans
     * 
     */  
       
    plan idling intention: idle {
			if status > 3 {
				status <- status -1;
				my_icon <- waiting;	
			}else {    	
	 			my_icon <- purple_lock;
       			status <- 1;
 				
 				// update knowledge
				in_know <- intitial_in_know + man + emp;
				if in_know < 0 {
					in_know <- intitial_in_know;
				} 				
				// update pressure and funds
				pre_mar <- sum_outdegree/degree_of_market_pressure;
				// diagnostic aggregate only -- see check_inertia for why this no longer drives in_res/desire.
				if gov_leg < 0 or gov_fin < 0 {
					pressure <- (pre_mar + pre_cus + gov_leg/2 + gov_fin/2 + com)/5;					
				}else {
					pressure <- (pre_mar + pre_cus + gov_leg + gov_fin + com)/5;				
				}	
				if pressure < 0 {
					pressure <- 0.0;
				}
				// Eq.34: same fix as check_inertia -- premar+precus+govleg+govfin, no com.
				float market_growth_terms <- pre_mar + pre_cus + gov_leg + gov_fin;
				// v2.34: in_res = base resources x (1 + current terms), see v2.34 note (1).
				if in_res_base < 0 { in_res_base <- in_res; }
				last_pressure <- market_growth_terms;
				in_res <- in_res_base * max([0.0, 1 + market_growth_terms]);  	
				// update funds and costs
				funds <- (in_res + ra * int(cycle/12) + fin_matching);	// Eq.35, now includes fin_matching
				if man < 0 and emp < 0 {
					cost <- initial_cost + (-1*( man/2 + emp/2)); 
				}else if man < 0 and emp > 0 {
					cost <- initial_cost + (-1*( man/2) + emp/2);  
				}else if man > 0 and emp < 0 {
					cost <- initial_cost + (-1*( emp/2) + man/2); 				
				}else {
					cost <- initial_cost + man/2 + emp/2; 				
				}
				
				// update probabilities -- Eq.38, independently weighted (see check_inertia)
      		 	prob_cost <- 1/(1+exp(-2.75*(funds-cost)));
      		 	desire_adopt <- 1/(1+exp(-(d_prob_cost*prob_cost + d_precus*pre_cus + d_premar*pre_mar
      		 		+ d_com*com + d_govleg*gov_leg + d_govfin*gov_fin + d_man*man + d_emp*emp
      		 		+ d_in_know*in_know - desire_adopt_constant)));

				do remove_desire(predicate:idle);
     	 		do remove_desire(predicate:adopt);
     	 		// FIX (v2.0/v2.1): explicit weighted-random pick with a positivity floor, see check_inertia above.
     	 		float adopt_w <- max(0.001, desire_adopt);
     	 		float other_w <- max(0.001, 1-desire_adopt);
     	 		string chosen_intention <- rnd_choice(["adopt"::adopt_w,
     	 			"check_improvements"::other_w, "idle"::other_w]);
     	 		if chosen_intention = "adopt" {
     	 			do add_desire(predicate:adopt, strength: desire_adopt);
     	 		} else if chosen_intention = "check_improvements" {
     	 			do add_desire(predicate:check_improvements, strength: 1-desire_adopt);
     	 		} else {
     	 			do add_desire(predicate:idle, strength: 1-desire_adopt);
     	 		}
			}
	}

	/*
	 * check improvement will look if there is room for improvement meaning if the costs can be increased or if they are maxed out
	 * if costs can be increased the agent will decide where to apply an improvement based on a probability
	 * all other desires get removed from the available list and only the improvements are available
	 */
    plan improve_odds intention: check_improvements {
    	/*
    	 * REDESIGN (v2.25, revised): improve_know was briefly removed as an independently-
    	 * selectable option, on the reasoning that the design diagram shows Employees and
    	 * Management as the only two investable boxes with Internal Knowledge rising purely as
    	 * their consequence. Reconsidered given a distinction the diagram doesn't rule out:
    	 * buying external knowledge (consulting, training, licensed expertise) is a genuinely
    	 * different strategy from investing in people -- a faster, more transactional fix that
    	 * doesn't touch headcount or organisational capability, versus building lasting capacity
    	 * through staff. This is the standard "make vs. buy" distinction for acquiring
    	 * technological capability in the innovation-adoption literature. improve_know is
    	 * restored as a third option on that basis -- not as a cheaper shortcut to the same
    	 * outcome as improving man/emp (it never was: it only ever touches in_know and cost, with
    	 * no cross-effect on man/emp, unlike the other two), but as a structurally distinct,
    	 * narrower alternative.
    	 */
	 		float probability_in_know <- max(0.01, 1 - in_know);
	 		float probability_man <- max(0.01, 1 - man);
	 		float probability_emp <- max(0.01, 1 - emp);
	 		my_icon <- improvement;
       		status <- 3;    		
       		if cost <= 2 {
       			do remove_desire(predicate:idle);
      			do remove_desire(predicate:adopt);
      			do remove_desire(predicate:check_improvements);
      			/*
      			 * FIX (v2.0): explicit weighted-random pick, same rationale as check_inertia/idling
      			 * above. This preserves the intended stochastic behaviour (probability_in_know/
      			 * probability_man/probability_emp as genuine selection weights) without depending on
      			 * probabilistic_choice, so the crash fixed in v1.9 can't recur here either.
      			 */
      			string chosen_improvement <- rnd_choice(["improve_know"::probability_in_know,
      				"improve_man"::probability_man, "improve_emp"::probability_emp]);
      			if chosen_improvement = "improve_know" {
      				do add_desire(predicate:improve_know, strength: probability_in_know);
      			} else if chosen_improvement = "improve_man" {
      				do add_desire(predicate:improve_man, strength: probability_man);
      			} else {
      				do add_desire(predicate:improve_emp, strength: probability_emp);
      			}
       		}else{
       			do remove_desire(predicate:adopt);
      			do remove_desire(predicate:check_improvements);
    		  	do add_desire(predicate:idle, strength: 1.0);
       		}
       }
       
       
     /*
      * improve_know / improve_man / improve_emp
      * based on how much costs and the specific aspect can be increased the agent will adjust those values 
      * for knowledge it's a one to one increase to costs as for man and emp it's a 1 to 2 ratio
      * since there is a correlation between in_know -> man and emp and increase in either of the two will also net an increase in the internal knowledge
      * 	a collective update was considered to check if an improvement occurred and model it closer to a Bayesian network but the increased performance of the current
      * 	implementation outweighs the closer "theoretical" approach
      */         
    /*
     * RESTORED (v2.25, revised): improving_know plan. improve_know is a selectable intention
     * again (see improve_odds above) -- "buying" external knowledge (consulting, training,
     * licensed expertise) directly, distinct from building capability via man/emp. Only touches
     * in_know and cost -- no cross-effect on man/emp, unlike improving_man/improving_emp, which
     * is what makes this a structurally different choice rather than a cheaper shortcut to the
     * same outcome.
     */
    plan improving_know intention: improve_know {
       		float difference_cost <- 1 - cost;
       		float difference_in_know <- 1- in_know;   
	 		my_icon <- improvement_know;
       		status <- 4;			// FIX (v2.25): 1 idle cycle, not 2 -- see improving_man for full reasoning
       		/*
       		 * FIX (v2.25): magnitudes halved throughout, same reasoning as improving_man/
       		 * improving_emp -- the largest tier previously granted +0.4 to in_know alone (no
       		 * man/emp cross-effect here, unlike those two) for one improvement cycle, which is a
       		 * large fraction of the additional gap the new, higher desire_adopt_constant is
       		 * meant to require agents to close gradually.
       		 */
       		if cost >= 1{
       			
       		}else if in_know < 0.2 {
       			initial_cost <- initial_cost + 0.2;
       			intitial_in_know <- intitial_in_know + 0.2;
       		}else if  in_know < 0.5 {
       			initial_cost <- initial_cost + 0.1;
       			intitial_in_know <- intitial_in_know + 0.1;     			
       		}else if in_know < 0.75 {
       			initial_cost <- initial_cost + 0.05;
       			intitial_in_know <- intitial_in_know + 0.05;	
       		}else {
      			initial_cost <- initial_cost + 0.025;
       			intitial_in_know <- intitial_in_know + 0.025;
       		}
			do remove_desire(predicate:improve_know);
			do remove_desire(predicate:improve_man);
			do remove_desire(predicate:improve_emp);  
    		do add_desire(predicate:idle, strength: 1.0);
       } 
      plan improving_man intention: improve_man {
       		float difference_cost <- 1 - cost;
       		float difference_man <- 1- man;   
	 		my_icon <- improvement_man;
       		/*
       		 * FIX (v2.25): status was 5, giving 2 idle-decrement cycles before the redecision
       		 * fires (5->4->3, else branch on the 3rd idling call) -- one more than intended.
       		 * status <- 4 gives exactly 1 idle/absorption cycle (4->3, else branch next call),
       		 * matching the author's specified 4-step pattern: decide, apply, idle, redecide.
       		 */
       		status <- 4;
       		/*
       		 * FIX (v2.25): magnitudes halved throughout, following the author's concern that a
       		 * single improvement cycle could cover too much of the gap introduced by raising
       		 * desire_adopt_constant to -3.0 -- the largest tier (man/emp<0.2) previously granted
       		 * +0.4 to the factor AND +0.4 to in_know (a combined +0.8 to desire_adopt's raw sum)
       		 * for one improvement cycle, which is close to the entire additional gap the new,
       		 * higher constant is meant to require agents to close gradually.
       		 */
       		if man < 0 {
       			initial_cost <- initial_cost - 0.025;
       			man <- man + 0.05;
       		}else if man < 0.2 {
       			initial_cost <- initial_cost + 0.1;
       			man <- man + 0.2;
       			intitial_in_know <- intitial_in_know + 0.2;
       		}else if man < 0.5 {
       			initial_cost <- initial_cost + 0.075;
       			man <- man + 0.15; 
       			intitial_in_know <- intitial_in_know + 0.15;    			
       		}else if man < 0.75 {
       			initial_cost <- initial_cost + 0.05;
       			man <- man + 0.1;
       			intitial_in_know <- intitial_in_know + 0.1;	
       		}else {
       			initial_cost <- initial_cost + 0.025;
       			man <- man + 0.05;
       			intitial_in_know <- intitial_in_know + 0.05;
       		}
			do remove_desire(predicate:improve_know);
			do remove_desire(predicate:improve_man);
			do remove_desire(predicate:improve_emp);  
    		do add_desire(predicate:idle, strength: 1.0);
       }  
       plan improving_emp intention: improve_emp {
       		float difference_cost <- 1 - cost;
       		float difference_emp <- 1- emp;   
	 		my_icon <- improvement_emp;
       		status <- 4;			// FIX (v2.25): 1 idle cycle, not 2 -- see improving_man for full reasoning
       		if emp < 0 {
       			initial_cost <- initial_cost - 0.025;
       			emp <- emp + 0.05;
       		}else if emp < 0.2 {
       			initial_cost <- initial_cost + 0.1;
       			emp <- emp + 0.2;
       			intitial_in_know <- intitial_in_know + 0.2;
       		}else if emp < 0.5 {
       			initial_cost <- initial_cost + 0.075;
       			emp <- emp + 0.15;
       			intitial_in_know <- intitial_in_know + 0.15;     			
       		}else if emp < 0.75 {
      			initial_cost <- initial_cost + 0.05;
       			emp <- emp + 0.1;
       			intitial_in_know <- intitial_in_know + 0.1;	
       		}else {
       			initial_cost <- initial_cost + 0.025;
       			emp <- emp + 0.05;
       			intitial_in_know <- intitial_in_know + 0.05;
       		}
			do remove_desire(predicate:improve_know);
			do remove_desire(predicate:improve_man);
			do remove_desire(predicate:improve_emp);  
    		do add_desire(predicate:idle, strength: 1.0);
       }  
   
  
  
	/*
	 * formatting of the output
	 * the desire_adopt will be at the same location as the icon but 1 layer higher so it's visible on top of the icon
	 */  
    aspect default {
		draw my_icon size: 400;    	
     	//draw string(outdegree with_precision 2) depth: 1 size: 10050 border: #black color: #black; //desire_adopt
     	draw string(desire_adopt with_precision 2) depth: 1 font:font("Helvetica", 30) rotate: 0  border: #black color: #black; //desire_adopt
    }
}


/*
 * species enterprise parent: org {
 * species medium-sized-enterprise parent: org {
 * species small-business parent: org {
 * species it-startup parent: org {
 * 
 */
species enterprise parent: org {
	int type_org <- 1;														// fixed 1 for enterprise
	float gov_tie_strength <- 0.7;											// Triple Helix: strong government proximity via scale/lobbying (v2.23)
	float gov_leg_multiplier <- 1.0;										// NIS2 essential-entity tier -- highest exposure (v2.23)
	float gov_fin_multiplier <- 0.6;										// large-firm subsidy crowding-out, less effective per unit (v2.23)

	float emp <- ((capacity_spread = 0.0) ? rnd(-1.0, 1.0) : (((((rnd(-1.0, 1.0) + 1.0) / 2.0) ^ (3.0 ^ (-capacity_spread * (1.0)))) * 2.0) - 1.0));														// -1 -> 1
	float man <- ((capacity_spread = 0.0) ? rnd(-1.0, 1.0) : (((((rnd(-1.0, 1.0) + 1.0) / 2.0) ^ (3.0 ^ (-capacity_spread * (1.0)))) * 2.0) - 1.0)); 														// -1 -> 1

 	float gov_fin <- gov_tie_strength*gov_fin_multiplier*gov_subsidy_amount + (1-gov_tie_strength)*rnd(-1.0,1.0);
  	float gov_leg <- gov_tie_strength*gov_leg_multiplier*legal_stringency + (1-gov_tie_strength)*rnd(-1.0,1.0);
   	float pre_cus<- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (1.0)));													// 0 -> 1
   
   	float in_know <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (1.0))); 													// the initial value will only be knowledge of the company and later combined with human knowledge
   																			// 0 -> 1		
	float in_res <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (1.0))); 													// 0 -> 1
   	
   	float cost <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-1.0))); 														// 0 -> 1	initial assignment can change due to the influence of man/emp to -1 -> 2	
	float funds <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (1.0)));   													// 0 -> 1  for initial assignment can change due to gov_fin but will change each 12 cycles by addition of ra 
	float ra <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (1.0)));     													// R+  {Adjustment weight to the yearly increase of available internal resources. 
																			// 		A higher number implies the company is willing to set aside more money for the process of adoption.
																			//		This number should be > 0.}

    image_file green_lock <- image_file("../includes/Icons/enter_green_lock.png");
    image_file red_lock <- image_file("../includes/Icons/enter_red_lock.png");
    image_file purple_lock <- image_file("../includes/Icons/enter_purple_lock.png");
	image_file improvement <- image_file("../includes/Icons/enter_improv.png");   
	image_file improvement_know <- image_file("../includes/Icons/enter_know.png");  	
	image_file improvement_man <- image_file("../includes/Icons/enter_man.png");  	
	image_file improvement_emp <- image_file("../includes/Icons/enter_emp.png");  	
	image_file waiting <- image_file("../includes/Icons/enter_waiting.png");  	
	image_file my_icon <- red_lock; 
}
species enterprise_medium parent: org {
	int type_org <- 2;														// fixed 2 for enterprise_medium
	float gov_tie_strength <- 0.8;											// Triple Helix: stands in for the research-institution/university role (v2.23)
	float gov_leg_multiplier <- 0.7;										// NIS2 important-entity tier (v2.23)
	float gov_fin_multiplier <- 0.8;										// moderate subsidy effectiveness (v2.23)

	float emp <- ((capacity_spread = 0.0) ? rnd(-1.0, 1.0) : (((((rnd(-1.0, 1.0) + 1.0) / 2.0) ^ (3.0 ^ (-capacity_spread * (0.5)))) * 2.0) - 1.0));														// -1 -> 1
	float man <- ((capacity_spread = 0.0) ? rnd(-1.0, 1.0) : (((((rnd(-1.0, 1.0) + 1.0) / 2.0) ^ (3.0 ^ (-capacity_spread * (0.5)))) * 2.0) - 1.0)); 														// -1 -> 1

 	float gov_fin <- gov_tie_strength*gov_fin_multiplier*gov_subsidy_amount + (1-gov_tie_strength)*rnd(-1.0,1.0);
  	float gov_leg <- gov_tie_strength*gov_leg_multiplier*legal_stringency + (1-gov_tie_strength)*rnd(-1.0,1.0);
   	float pre_cus<- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (0.5)));													// 0 -> 1
   
   	float in_know <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (0.5))); 													// the initial value will only be knowledge of the company and later combined with human knowledge
   																			// 0 -> 1		
	float in_res <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (0.5))); 													// 0 -> 1
   	
   	float cost <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-0.5))); 														// 0 -> 1	initial assignment can change due to the influence of man/emp to -1 -> 2	
	float funds <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (0.5)));   													// 0 -> 1  for initial assignment can change due to gov_fin but will change each 12 cycles by addition of ra 
	float ra <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (0.5)));     													// R+  {Adjustment weight to the yearly increase of available internal resources. 
																			// 		A higher number implies the company is willing to set aside more money for the process of adoption.
																			//		This number should be > 0.}
	
	image_file green_lock <- image_file("../includes/Icons/middle_green_lock.png");
    image_file red_lock <- image_file("../includes/Icons/middle_red_lock.png");
    image_file purple_lock <- image_file("../includes/Icons/middle_purple_lock.png");
	image_file improvement <- image_file("../includes/Icons/middle_improv.png");   
	image_file improvement_know <- image_file("../includes/Icons/middle_know.png");  	
	image_file improvement_man <- image_file("../includes/Icons/middle_man.png");  	
	image_file improvement_emp <- image_file("../includes/Icons/middle_emp.png");  	
	image_file waiting <- image_file("../includes/Icons/middle_waiting.png");  	
	image_file my_icon <- red_lock; 	
}
species business_small parent: org {
	int type_org <- 3;														// fixed 3 for business_small
	float gov_tie_strength <- 0.4;											// weaker government proximity, matching this type's lower network connectivity elsewhere (v2.23)
	float gov_leg_multiplier <- 0.3;										// NIS2 below-threshold tier -- often exempt or lightly covered (v2.23)
	float gov_fin_multiplier <- 1.2;										// SME-targeted subsidy effectiveness boost (v2.23)

	float emp <- ((capacity_spread = 0.0) ? rnd(-1.0, 1.0) : (((((rnd(-1.0, 1.0) + 1.0) / 2.0) ^ (3.0 ^ (-capacity_spread * (-1.0)))) * 2.0) - 1.0));														// -1 -> 1
	float man <- ((capacity_spread = 0.0) ? rnd(-1.0, 1.0) : (((((rnd(-1.0, 1.0) + 1.0) / 2.0) ^ (3.0 ^ (-capacity_spread * (-1.0)))) * 2.0) - 1.0)); 														// -1 -> 1

 	float gov_fin <- gov_tie_strength*gov_fin_multiplier*gov_subsidy_amount + (1-gov_tie_strength)*rnd(-1.0,1.0);
  	float gov_leg <- gov_tie_strength*gov_leg_multiplier*legal_stringency + (1-gov_tie_strength)*rnd(-1.0,1.0);
   	float pre_cus<- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-1.0)));													// 0 -> 1
   
   	float in_know <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-1.0))); 													// the initial value will only be knowledge of the company and later combined with human knowledge
   																			// 0 -> 1		
	float in_res <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-1.0))); 													// 0 -> 1
   	
   	float cost <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (1.0))); 														// 0 -> 1	initial assignment can change due to the influence of man/emp to -1 -> 2	
	float funds <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-1.0)));   													// 0 -> 1  for initial assignment can change due to gov_fin but will change each 12 cycles by addition of ra 
	float ra <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-1.0)));     													// R+  {Adjustment weight to the yearly increase of available internal resources. 
																			// 		A higher number implies the company is willing to set aside more money for the process of adoption.
																			//		This number should be > 0.}
	
	image_file green_lock <- image_file("../includes/Icons/small_green_lock.png");
    image_file red_lock <- image_file("../includes/Icons/small_red_lock.png");
    image_file purple_lock <- image_file("../includes/Icons/small_purple_lock.png");
	image_file improvement <- image_file("../includes/Icons/small_improv.png");   
	image_file improvement_know <- image_file("../includes/Icons/small_know.png");  	
	image_file improvement_man <- image_file("../includes/Icons/small_man.png");  	
	image_file improvement_emp <- image_file("../includes/Icons/small_emp.png");  	
	image_file waiting <- image_file("../includes/Icons/small_waiting.png");  	
	image_file my_icon <- red_lock; 	
}
species startup_it parent: org {
	int type_org <- 4;														// fixed 4 for startup_it
	float gov_tie_strength <- 0.4;											// weaker government proximity, matching this type's lower network connectivity elsewhere (v2.23)
	float gov_leg_multiplier <- 0.3;										// NIS2 below-threshold tier -- often exempt or lightly covered (v2.23)
	float gov_fin_multiplier <- 1.2;										// SME-targeted subsidy effectiveness boost (v2.23)

	float emp <- ((capacity_spread = 0.0) ? rnd(-1.0, 1.0) : (((((rnd(-1.0, 1.0) + 1.0) / 2.0) ^ (3.0 ^ (-capacity_spread * (0.5)))) * 2.0) - 1.0));														// -1 -> 1
	float man <- rnd(-1.0, 1.0); 														// -1 -> 1

 	float gov_fin <- gov_tie_strength*gov_fin_multiplier*gov_subsidy_amount + (1-gov_tie_strength)*rnd(-1.0,1.0);
  	float gov_leg <- gov_tie_strength*gov_leg_multiplier*legal_stringency + (1-gov_tie_strength)*rnd(-1.0,1.0);
   	float pre_cus<- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-0.5)));													// 0 -> 1
   
   	float in_know <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (0.5))); 													// the initial value will only be knowledge of the company and later combined with human knowledge
   																			// 0 -> 1		
	float in_res <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-0.5))); 													// 0 -> 1
   	
   	float cost <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (0.5))); 														// 0 -> 1	initial assignment can change due to the influence of man/emp to -1 -> 2	
	float funds <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-0.5)));   													// 0 -> 1  for initial assignment can change due to gov_fin but will change each 12 cycles by addition of ra 
	float ra <- rnd(0.0, 1.0) ^ (3.0 ^ (-capacity_spread * (-0.5)));     													// R+  {Adjustment weight to the yearly increase of available internal resources. 
																			// 		A higher number implies the company is willing to set aside more money for the process of adoption.
																			//		This number should be > 0.}
	
	
	
	image_file green_lock <- image_file("../includes/Icons/start_green_lock.png");
    image_file red_lock <- image_file("../includes/Icons/start_red_lock.png");
    image_file purple_lock <- image_file("../includes/Icons/start_purple_lock.png");
	image_file improvement <- image_file("../includes/Icons/start_improv.png");   
	image_file improvement_know <- image_file("../includes/Icons/start_know.png");  	
	image_file improvement_man <- image_file("../includes/Icons/start_man.png");  	
	image_file improvement_emp <- image_file("../includes/Icons/start_emp.png");  	
	image_file waiting <- image_file("../includes/Icons/start_waiting.png");  	
	image_file my_icon <- red_lock; 	
}


species socialLinkRepresentation{
    org origin;
    agent destination;
    rgb my_color;
    
    aspect base{
        draw line([origin,destination],50.0) color: my_color end_arrow:10;
    }
}

/*
 * =====================================================================================
 *  EXPERIMENTS
 * =====================================================================================
 *
 *  The article uses the V236_* experiments only (from V236_Baseline_W01_10 on). Scenario_* and Diag_*
 *  are earlier experiments, kept for the record (see the overview at the top of the file).
 *
 *  The old "batch" was a GUI experiment whose init{} looped 50x calling `create simulation`.
 *  That runs 50 full simulation instances *inside one GUI experiment*, each one still paying
 *  for display-species updates, icon drawing, and (previously) the O(n^2) link reflex —
 *  overhead nobody is watching in a batch context. GAMA's native `type: batch` experiment
 *  is built for exactly this: it runs simulations headless, supports seeded repeats, proper
 *  parameter sweeps, and `until:` stop conditions, and is the natural place to define the
 *  concept paper's five scenarios as distinct, comparable parameter sets.
 *
 *  Every batch experiment below sets enable_link_visualization <- false, since there's no
 *  display consuming it — this alone removes the reflex's O(n^2)-per-cycle cost entirely
 *  for batch runs.
 * =====================================================================================
 */

/*
 * GUI EXPERIMENTS
 * Agent_Model shows one run with the map, adoption curves by size class and type, and the drivers
 * behind them. The defaults (world 1, capacity spread s = 1, no support) are run 1 of world 1 of
 * V236_Cap100_Baseline_W01_10: large organisations adopt within a few cycles, SMEs reach 50% 16 cycles
 * after them and need 188 cycles to finish. Other worlds start from the population used in the batch
 * runs with run seed world x 1000 + 1. Parameters take effect on reload
 * (the display switch at once).
 * Things to try:
 *   - Support goes to "uniform" or "sme": how much of the SME lag does the same budget remove?
 *   - Capacity spread 0: with equal starting capacity there is no systematic lag, although single runs differ.
 *   - Random starting inertia on: bounds 15 (large) and 5 (SME) give the bureaucracy scenario, 5 and 15
 *     the resource-buffer scenario of the article (there with capacity spread 0).
 *   - World 0: a new random starting population on every reload.
 * Map: office tower = enterprise, office building = medium enterprise, shop = small business, rocket =
 * IT startup. Red padlock = still in the inertia phase, purple padlock or clock = waiting, green padlock =
 * adopted; the other small icons show which factor is being improved. The number is the current desire
 * to adopt (0 to 1).
 */
experiment Agent_Model type: gui {
    bool show_links <- false;				// links whose two organisations trust each other on average

    category "Starting population" expanded: true;
    category "Government support" expanded: true;
    parameter "World (starting population, 0 = random)" var: world_seed init: 1.0 min: 0.0 max: 60.0 step: 1.0 category: "Starting population";
    parameter "Capacity spread s (0 = equal capacity)" var: capacity_spread init: 1.0 min: 0.0 max: 1.5 step: 0.5 category: "Starting population";
    parameter "Number of organisations (30 x scale)" var: agent_count_scale init: 2 min: 1 max: 4 category: "Starting population";

    parameter "Support goes to" var: gov_target init: "none" among: ["none", "uniform", "sme"] category: "Government support";
    parameter "Budget b per organisation in the population" var: gov_budget_per_org init: 0.5 min: 0.0 max: 1.0 step: 0.25 category: "Government support";

    parameter "Top-down seeding (eager enterprises)" var: scenario_topdown init: false category: "Seeding and inertia";
    parameter "Bottom-up seeding (eager SMEs)" var: scenario_bottomup init: false category: "Seeding and inertia";
    parameter "Random starting inertia" var: randomize_starting_inertia init: false category: "Seeding and inertia";
    parameter "Upper bound, large organisations" var: starting_inertia_large init: 15.0 min: 0.0 max: 20.0 category: "Seeding and inertia";
    parameter "Upper bound, SMEs" var: starting_inertia_sme init: 5.0 min: 0.0 max: 20.0 category: "Seeding and inertia";

    parameter "Constant C (higher = more reluctant)" var: desire_adopt_constant init: 3.0 min: 1.5 max: 4.0 step: 0.5 category: "Decision";
    parameter "Show the trusted links on the map" var: show_links category: "Display";

    bool stopped <- false;

    init {
        rng <- "mersenne";						// as in the batch experiments
        enable_link_visualization <- false;		// would create link agents, which use random numbers and change the run
        differentiate_inertia_by_type <- true;	// only takes effect with random starting inertia
        scenario_label <- "gui";
        trajectory_output_path <- "Results/gui/" + model_version + "_gui_run.csv";	// rows are appended on every run
    }

    // pauses once when every organisation has adopted (experiment level, so batch runs are not affected)
    reflex pause_at_full_adoption when: (not stopped) and (simulation.finished_adopting >= simulation.organisations) {
        stopped <- true;
        ask simulation { do pause; }
    }

    output synchronized: true {
        layout horizontal([0::5000, vertical([1::3400, 2::3300, 3::3300])::5000]) tabs: true editors: false;

        monitor "Adopted" value: string(finished_adopting) + " of " + organisations;
        monitor "Cycle at 50% adoption, large" value: (large_cycle_50pct < 0) ? "not reached" : string(large_cycle_50pct);
        monitor "Cycle at 50% adoption, SME" value: (sme_cycle_50pct < 0) ? "not reached" : string(sme_cycle_50pct);
        monitor "SME lag at 50% (cycles)" value: ((large_cycle_50pct < 0) or (sme_cycle_50pct < 0)) ? "not reached" : string(sme_cycle_50pct - large_cycle_50pct);
        monitor "Cycle at 100% adoption" value: (cycle_100pct < 0) ? "not reached" : string(cycle_100pct);

        display map type: 2d {
            // icon by type and state; below it the desire to adopt of organisations that have not adopted yet
            // (positions are pulled in by 8% so that icons at the border stay visible)
            graphics "organisations" {
                point centre <- world.shape.location;
                list<org> all_orgs <- list<org>(enterprise + enterprise_medium + business_small + startup_it);
                if show_links {
                    loop o over: all_orgs {
                        loop d over: all_orgs where ((each.name != o.name) and (o.trust + each.trust > 0.0)) {
                            draw line([centre + (o.location - centre) * 0.92, centre + (d.location - centre) * 0.92]) color: rgb(150, 150, 150, 60);
                        }
                    }
                }
                loop o over: all_orgs {
                    draw o.my_icon size: 400 at: centre + (o.location - centre) * 0.92;
                }
                loop o over: all_orgs where (each.status != 8) {
                    draw string(o.desire_adopt with_precision 2) font: font("Helvetica", 13, #bold) color: #black
                        at: centre + (o.location - centre) * 0.92 + {0, 310} anchor: #center;
                }
            }
        }
        display adoption_by_size type: 2d refresh: every(1#cycle) {
            chart "Adoption by size class" type: series x_label: "Cycle" y_label: "% adopted" y_range: {0, 100} {
                data "Large organisations" value: 100.0 * large_finished_adopting / nb_large color: #black marker: false thickness: 2.0;
                data "SMEs" value: 100.0 * sme_finished_adopting / nb_sme color: rgb(213, 94, 0) marker: false thickness: 2.0;
            }
        }
        display adoption_by_type type: 2d refresh: every(1#cycle) {
            chart "Adoption by type" type: series x_label: "Cycle" y_label: "% adopted" y_range: {0, 100} {
                data "Enterprise" value: 100.0 * (enterprise count (each.status = 8)) / nb_enterprise color: #black marker: false thickness: 2.0;
                data "Medium enterprise" value: 100.0 * (enterprise_medium count (each.status = 8)) / nb_enterprise_medium color: #blue marker: false thickness: 2.0;
                data "Small business" value: 100.0 * (business_small count (each.status = 8)) / nb_business_small color: #green marker: false thickness: 2.0;
                data "IT startup" value: 100.0 * (startup_it count (each.status = 8)) / nb_startup_it color: #red marker: false thickness: 2.0;
            }
        }
        // adopters keep the desire they had when they adopted
        display drivers type: 2d refresh: every(1#cycle) {
            chart "Mean desire to adopt and market pressure" type: series x_label: "Cycle" y_label: "0 to 1" y_range: {0, 1} {
                data "Desire, large" value: (sum(enterprise collect each.desire_adopt) + sum(enterprise_medium collect each.desire_adopt)) / nb_large color: #black marker: false thickness: 2.0;
                data "Desire, SMEs" value: (sum(business_small collect each.desire_adopt) + sum(startup_it collect each.desire_adopt)) / nb_sme color: rgb(213, 94, 0) marker: false thickness: 2.0;
                data "Market pressure" value: sum_outdegree / degree_of_market_pressure color: #gray marker: false thickness: 2.0;
            }
        }
    }
}

/*
 * Policy_Comparison runs the same world three times side by side: no support, the budget spread over
 * all organisations, and the same total budget for SMEs only. Starting population and run seed are
 * identical (run_index_offset undoes the simulation index in the run seed), so the curves differ only
 * through the support. With the defaults the runs end after 188, 172 and 122 cycles, as run 1 of world 1
 * in the V236_Cap100_* experiments. Single runs vary; the article compares means over 30 worlds.
 */
experiment Policy_Comparison type: gui {
    parameter "World (starting population)" var: world_seed init: 1.0 min: 1.0 max: 60.0 step: 1.0;
    parameter "Capacity spread s (0 = equal capacity)" var: capacity_spread init: 1.0 min: 0.0 max: 1.5 step: 0.5;
    parameter "Budget b per organisation in the population" var: gov_budget_per_org init: 0.5 min: 0.0 max: 1.0 step: 0.25;
    parameter "Constant C (higher = more reluctant)" var: desire_adopt_constant init: 3.0 min: 1.5 max: 4.0 step: 0.5;

    bool stopped <- false;

    init {
        rng <- "mersenne";
        enable_link_visualization <- false;
        scenario_label <- "No support";
        trajectory_output_path <- "Results/gui/" + model_version + "_gui_policy_comparison.csv";
        create simulation with: [rng::"mersenne", enable_link_visualization::false, gov_target::"uniform", scenario_label::"Uniform support",
            run_index_offset::-1, trajectory_output_path::"Results/gui/" + model_version + "_gui_policy_comparison.csv"];
        create simulation with: [rng::"mersenne", enable_link_visualization::false, gov_target::"sme", scenario_label::"SME-only support",
            run_index_offset::-2, trajectory_output_path::"Results/gui/" + model_version + "_gui_policy_comparison.csv"];
    }

    reflex pause_at_full_adoption when: (not stopped) and (simulations all_match (each.finished_adopting >= each.organisations)) {
        stopped <- true;
        ask simulations { do pause; }
    }

    permanent {
        display sme_adoption type: 2d refresh: every(1#cycle) {
            chart "SMEs" type: series x_label: "Cycle" y_label: "% adopted" y_range: {0, 100} {
                loop s over: simulations {
                    data s.scenario_label value: 100.0 * s.sme_finished_adopting / s.nb_sme marker: false thickness: 2.0
                        color: (s.gov_target = "sme") ? rgb(213, 94, 0) : ((s.gov_target = "uniform") ? rgb(0, 114, 178) : #gray);
                }
            }
        }
        display large_adoption type: 2d refresh: every(1#cycle) {
            chart "Large organisations" type: series x_label: "Cycle" y_label: "% adopted" y_range: {0, 100} {
                loop s over: simulations {
                    data s.scenario_label value: 100.0 * s.large_finished_adopting / s.nb_large marker: false thickness: 2.0
                        color: (s.gov_target = "sme") ? rgb(213, 94, 0) : ((s.gov_target = "uniform") ? rgb(0, 114, 178) : #gray);
                }
            }
        }
    }
}

/*
 * SCENARIO 1 — Random runs (baseline)
 * "Multiple random distributed values ... used for multiple simulations. A detailed
 *  statistical analysis can then be used to identify valuable information about the
 *  behaviour of agents and overall performance over a widespread distribution."
 * All internal/external factors keep their default rnd() initialisation; this batch
 * just repeats that many times with different seeds and records the diffusion curve.
 */
experiment Scenario_1_RandomBaseline type: batch repeat: 300 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:300 = 300 simulations total.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        /*
         * DIAGNOSTIC (v2.25): two consecutive n=300 runs of this exact experiment produced
         * opposite-sign, both highly significant SME-vs-large results (+44.9 then -55.1 cycles,
         * t=22 and t=-20). Ruled out duplicate/reused seeds (300 genuinely distinct seed values
         * both times) and ruled out "genuine high per-simulation variance" (within one run,
         * 90.7% of individual simulations agreed on direction -- not the roughly-balanced spread
         * real path-dependent variance would produce). This points to GAMA's default RNG
         * (unset until now, so whatever headless batch mode silently resolves to) not providing
         * properly independent per-replicate streams despite genuinely distinct seed values --
         * a documented risk when seeds are drawn from a narrow range (all our seeds are floats
         * in [0,1]) without being properly spread across the generator's full internal state.
         * Explicitly setting the generator, rather than relying on an unstated default, is the
         * concrete, low-risk thing to test first.
         * RESOLVED (v2.28 to v2.31): neither the generator nor the launches were the cause. All
         * replicates of one batch launch share one starting population, because GAMA applies the
         * replicate seed after init. world_seed now controls the population explicitly.
         */
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1_random_baseline.csv";
    }
}

/*
 * SCENARIO 1B — High-resolution baseline (v2.16)
 * Same conditions as Scenario 1 (baseline, no interventions), but targeted specifically at
 * producing a properly-resolved diffusion curve via the 1%-granularity tracker above, rather
 * than the 13-checkpoint milestone set. Deliberately NOT part of a full-suite re-run -- only
 * the curve-shape claim needs this resolution; every other scenario's comparisons (bar charts,
 * effect sizes between conditions) do not depend on it and were not re-run.
 * n=150: enough for a visually smooth averaged curve without re-running at the same n=300 scale
 * as the original baseline, given this is a targeted, single-purpose addition.
 */
experiment Scenario_1B_HighResolutionBaseline type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:150 = 150 simulations total.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1b_highres_baseline.csv";
    }
}

/*
 * SCENARIO 1C — Eq.38 constant comparison (v2.18)
 * Directly tests whether the original implementation's constant (-2, before the v2.0 "correction"
 * to the concept paper's specified -1.5) meaningfully changes the initial-surge behaviour found
 * in Scenario 1B. Three standalone experiments (one value each, nothing else varying per launch,
 * matching the pattern already proven safe for this kind of comparison), each using the same
 * fine-grained 1% tracker so the resulting curves are directly comparable to Figure 3.
 */
experiment Scenario_1C_ConstantCompare_1_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (constant fixed at 1.5, the concept paper's value) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Eq.38 constant" var: desire_adopt_constant among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1c_constant1_5.csv";
    }
}
experiment Scenario_1C_ConstantCompare_1_75 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (constant fixed at 1.75, midpoint) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Eq.38 constant" var: desire_adopt_constant among: [1.75];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1c_constant1_75.csv";
    }
}
experiment Scenario_1C_ConstantCompare_2_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (constant fixed at 2.0, the original pre-v2.0 implementation's value) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Eq.38 constant" var: desire_adopt_constant among: [2.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1c_constant2_0.csv";
    }
}

/*
 * SCENARIO 1C, continued (v2.19) — analytically-motivated higher values.
 * Neither historical value (1.5, the paper's spec, or 2.0, the original implementation) actually
 * sits far enough from the sigmoid argument's simulated cycle-0 distribution (mean~1.7, std~1.27)
 * to make immediate adoption a rare event -- both give 40-56% of agents an above-50% adoption
 * probability before any dynamics have run. Monte Carlo estimates: P(desire_adopt > 0.5) is ~16%
 * at C=3.0, ~8% at C=3.5, ~3% at C=4.0. Added to test whether this range both tames the surge AND
 * still reaches full adoption in reasonable time via the model's own growth dynamics (prob_cost
 * climbing as funds compound, pre_mar climbing as a network effect) -- the theoretical max sum is
 * 9, so all three remain reachable in principle.
 */
experiment Scenario_1C_ConstantCompare_3_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (constant fixed at 3.0, ~16% predicted immediate-adoption rate) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Eq.38 constant" var: desire_adopt_constant among: [3.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1c_constant3_0.csv";
    }
}
experiment Scenario_1C_ConstantCompare_3_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (constant fixed at 3.5, ~8% predicted immediate-adoption rate) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Eq.38 constant" var: desire_adopt_constant among: [3.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1c_constant3_5.csv";
    }
}
experiment Scenario_1C_ConstantCompare_4_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (constant fixed at 4.0, ~3% predicted immediate-adoption rate) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Eq.38 constant" var: desire_adopt_constant among: [4.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1c_constant4_0.csv";
    }
}

/*
 * SCENARIO 1D — Starting inertia comparison (v2.20)
 * Tests whether staggering WHEN agents first become eligible to decide (via a higher starting
 * inertia threshold, requiring more cumulative inertia_reduction to cross) changes the underlying
 * SHAPE of the diffusion curve, rather than just the SIZE of the initial-surge population found
 * across every desire_adopt_constant value tested in Scenario 1C. desire_adopt_constant is held
 * at its default throughout (1.5 when these were first run, 3.0 since v2.25) -- this scenario isolates the
 * inertia mechanism specifically, not a combination of both levers at once. Standalone
 * experiments (one starting_inertia value each, nothing else varying per launch), same
 * fine-grained 1% tracker as Scenario 1B/1C for direct comparison.
 * Deliberately scoped as an isolated look, not a full-suite change -- per the plan agreed with
 * the author, this is checked for an interesting effect first before deciding whether it's worth
 * carrying into the other six scenarios.
 */
experiment Scenario_1D_InertiaCompare_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (starting_inertia fixed at 0.0, the current/original behaviour) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [0.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia0.csv";
    }
}
experiment Scenario_1D_InertiaCompare_2 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (starting_inertia fixed at 2.0) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [2.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia2.csv";
    }
}
experiment Scenario_1D_InertiaCompare_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (starting_inertia fixed at 5.0) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [5.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia5.csv";
    }
}
experiment Scenario_1D_InertiaCompare_10 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (starting_inertia fixed at 10.0) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia10.csv";
    }
}
experiment Scenario_1D_InertiaCompare_20 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (starting_inertia fixed at 20.0) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia20.csv";
    }
}

/*
 * SCENARIO 1D, continued (v2.21) — finer sweep around the inertia=10 anomaly.
 * Scenario 1D's five-point sweep (0/2/5/10/20) found a genuine, reproducible non-monotonic
 * effect: inertia=10 produced a mean completion time of 217.5 cycles, far above both its
 * neighbours (5: 53.8, 20: 92.0), driven specifically by an unusually long tail rather than a
 * shift in the majority's behaviour (the curve reaches ~90% on a similar timeline to the other
 * values, then plateaus for well over 100 additional cycles). Not attributable to a handful of
 * outliers -- median (215.0) closely tracks the mean, and the full range (189-276) doesn't
 * overlap either neighbour's range at all. Six standalone experiments bracketing the anomaly
 * (7/8/9/11/12/15) to see whether it's a real, localised effect at a specific narrow threshold or
 * a smoother, broader transition that the original five-point sweep was simply too coarse to see.
 */
experiment Scenario_1D_InertiaCompare_7 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [7.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia7.csv";
    }
}
experiment Scenario_1D_InertiaCompare_8 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [8.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia8.csv";
    }
}
experiment Scenario_1D_InertiaCompare_9 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [9.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia9.csv";
    }
}
experiment Scenario_1D_InertiaCompare_11 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [11.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia11.csv";
    }
}
experiment Scenario_1D_InertiaCompare_12 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [12.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia12.csv";
    }
}
experiment Scenario_1D_InertiaCompare_15 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia" var: starting_inertia among: [15.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1d_inertia15.csv";
    }
}

/*
 * SCENARIO 1E — Random (per-agent) starting inertia (v2.21)
 * Directly tests the "delay vs. stagger" distinction found in Scenario 1D: a single fixed
 * starting_inertia shared by every agent delayed the population's first-decision wave without
 * spreading it out. Here each agent instead draws its OWN starting inertia independently from
 * [0, starting_inertia] (randomize_starting_inertia <- true), which should produce genuine
 * variance in when different agents first become eligible to decide, rather than a shared
 * threshold crossed collectively. Same three upper-bound values as a subset of Scenario 1D
 * (5, 10, 20) for direct fixed-vs-random comparison at matching parameters.
 */
experiment Scenario_1E_RandomInertiaCompare_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia (upper bound)" var: starting_inertia among: [5.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        randomize_starting_inertia <- true;
        trajectory_output_path <- model_version + "_scenario1e_randominertia5.csv";
    }
}
experiment Scenario_1E_RandomInertiaCompare_10 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia (upper bound)" var: starting_inertia among: [10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        randomize_starting_inertia <- true;
        trajectory_output_path <- model_version + "_scenario1e_randominertia10.csv";
    }
}
experiment Scenario_1E_RandomInertiaCompare_20 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Starting inertia (upper bound)" var: starting_inertia among: [20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        randomize_starting_inertia <- true;
        trajectory_output_path <- model_version + "_scenario1e_randominertia20.csv";
    }
}

/*
 * SCENARIO 1F — Type-differentiated inertia: two competing hypotheses (v2.22)
 * Neither direction is assumed correct; both are tested explicitly rather than building an
 * assumption into the model. Uses the same [5, 15] contrast magnitude already exercised in
 * Scenario 1D/1E for comparability -- the "low" group draws from [0,5], the "high" group from
 * [0,15].
 *  - Bureaucracy_LargeSlow: large organisations (more approval layers, more stakeholders) get
 *    the HIGH inertia range; SMEs (more agile once resourced) get the LOW range.
 *  - ResourceBuffer_SMESlow: SMEs (need to build up financial resources before starting) get the
 *    HIGH inertia range; large organisations (more existing slack) get the LOW range.
 * Compare both against Scenario 1E's uniform starting_inertia=10 result (same total contrast
 * magnitude, undifferentiated) to see whether type-differentiation changes the SME-large gap
 * beyond what the existing network-connectivity difference (outdegree_bound) already produces,
 * and in which direction.
 */
experiment Scenario_1F_Bureaucracy_LargeSlow type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // Large orgs draw from [0,15] (slow/bureaucratic), SMEs from [0,5] (agile).
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Large-org starting inertia (upper bound)" var: starting_inertia_large among: [15.0];
    parameter "SME starting inertia (upper bound)" var: starting_inertia_sme among: [5.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        trajectory_output_path <- model_version + "_scenario1f_bureaucracy_largeslow.csv";
    }
}
experiment Scenario_1F_ResourceBuffer_SMESlow type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // SMEs draw from [0,15] (need to build up resources first), large orgs from [0,5] (existing slack).
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Large-org starting inertia (upper bound)" var: starting_inertia_large among: [5.0];
    parameter "SME starting inertia (upper bound)" var: starting_inertia_sme among: [15.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        trajectory_output_path <- model_version + "_scenario1f_resourcebuffer_smeslow.csv";
    }
}

/*
 * SCENARIO 1G — Single government agent mechanism, small-scale test (v2.23)
 * Deliberately scoped as a small, targeted check before any large rerun -- same cautious pattern
 * used for every other new mechanism added to this model (1B, 1C, 1D, 1E, 1F all started this
 * way). Two conditions: no intervention (should reproduce the existing baseline, confirming the
 * new gov_fin/gov_leg formula is neutral when gov_subsidy_amount and legal_stringency are both
 * 0) and full intervention (subsidy=1, stringency=1, both weights doubled) to see the new
 * type-differentiated tie-strength/multiplier mechanism's effect directly, particularly on the
 * SME-large gap (via the existing, automatic group milestone log).
 */
experiment Scenario_1G_GovAgentTest_NoIntervention type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount" var: gov_subsidy_amount among: [0.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario1g_govagent_nointervention.csv";
    }
}
experiment Scenario_1G_GovAgentTest_FullIntervention type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount" var: gov_subsidy_amount among: [1.0];
    parameter "Financial-incentive desire weight" var: gov_desire_weight_govfin among: [2.0];
    parameter "Legal-mandate desire weight" var: gov_desire_weight_govleg among: [2.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario1g_govagent_fullintervention.csv";
    }
}

/*
 * SCENARIO 1H — Diagnostic: pre_mar / per-group adoption trajectory (v2.24)
 * Same parameters as Scenario_1G_GovAgentTest_FullIntervention (the condition that showed the
 * SME/large reversal), but with trajectory_log_interval set to 1 (every cycle, not every 5) for
 * maximum resolution during the critical early window -- the group milestone data already showed
 * the SME advantage visible by the 50% mark, which happens around cycle 2 in this condition, so
 * the default 5-cycle interval would only capture 1-2 points before the divergence is already
 * substantial. Purpose: directly see, cycle by cycle, whether SME or large agents' early adoption
 * is what drives the shared pre_mar signal up, using the new diagnostic columns added to
 * log_trajectory above (current_pre_mar, sum_outdegree, degree_of_market_pressure,
 * sme_finished_adopting, large_finished_adopting).
 */
experiment Scenario_1H_Diagnostic_PreMarTrajectory type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount" var: gov_subsidy_amount among: [1.0];
    parameter "Financial-incentive desire weight" var: gov_desire_weight_govfin among: [2.0];
    parameter "Legal-mandate desire weight" var: gov_desire_weight_govleg among: [2.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_log_interval <- 1;
        trajectory_output_path <- model_version + "_scenario1h_diagnostic_premar.csv";
    }
}


/*
 * SCENARIO 1I -- Baseline tipping-point ensemble (v2.28)
 * SUPERSEDED: the clustering by launch described here came from the starting population shared by all
 * replicates of a launch, not from tipping within runs (see v2.29 to v2.31).
 * Built following the discovery that pooling many replicates into one large-n experiment (as
 * Scenario 1 and every other scenario in this suite have done) implicitly assumes there is one
 * stable population mean to estimate. If the SME-large gap is genuinely bistable -- a small,
 * essentially random early advantage compounding via the shared pre_mar signal into a large,
 * self-reinforcing outcome within one realization, with which side gets that advantage varying
 * unpredictably between realizations -- then a pooled mean just reflects whichever direction
 * happened to dominate that particular run, which is exactly the instability chased at length
 * before this was understood as a designed property (fear of losing customers / fear of missing
 * out on new business, matching the concept's own process diagram) rather than a bug.
 * Structured as 20 independent, structurally identical invocations (repeat:30 each, matching
 * baseline conditions exactly) rather than one repeat:600 experiment, since the tipping behaviour
 * has been observed to operate at the level of each individual experiment invocation, not across
 * replicates pooled within one -- confirmed directly by the v2.27 continuous-run data, where
 * Scenario 1 tipped one direction despite running embedded in the same unbroken 16-hour session
 * as every other experiment. Each of the 20 gets its own output file (rather than a shared one
 * with an injected per-invocation ID) to avoid depending on any untested XML-level parameter-
 * injection mechanism, using the same repeated-near-identical-experiment-block pattern already
 * proven safe throughout this model (Scenario 1D's 11 inertia experiments, Scenario 6's 27
 * sensitivity experiments).
 */

experiment Scenario_1I_Ensemble_01 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 1 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_01.csv";
    }
}

experiment Scenario_1I_Ensemble_02 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 2 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_02.csv";
    }
}

experiment Scenario_1I_Ensemble_03 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 3 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_03.csv";
    }
}

experiment Scenario_1I_Ensemble_04 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 4 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_04.csv";
    }
}

experiment Scenario_1I_Ensemble_05 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 5 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_05.csv";
    }
}

experiment Scenario_1I_Ensemble_06 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 6 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_06.csv";
    }
}

experiment Scenario_1I_Ensemble_07 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 7 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_07.csv";
    }
}

experiment Scenario_1I_Ensemble_08 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 8 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_08.csv";
    }
}

experiment Scenario_1I_Ensemble_09 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 9 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_09.csv";
    }
}

experiment Scenario_1I_Ensemble_10 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 10 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_10.csv";
    }
}

experiment Scenario_1I_Ensemble_11 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 11 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_11.csv";
    }
}

experiment Scenario_1I_Ensemble_12 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 12 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_12.csv";
    }
}

experiment Scenario_1I_Ensemble_13 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 13 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_13.csv";
    }
}

experiment Scenario_1I_Ensemble_14 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 14 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_14.csv";
    }
}

experiment Scenario_1I_Ensemble_15 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 15 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_15.csv";
    }
}

experiment Scenario_1I_Ensemble_16 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 16 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_16.csv";
    }
}

experiment Scenario_1I_Ensemble_17 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 17 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_17.csv";
    }
}

experiment Scenario_1I_Ensemble_18 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 18 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_18.csv";
    }
}

experiment Scenario_1I_Ensemble_19 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 19 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_19.csv";
    }
}

experiment Scenario_1I_Ensemble_20 type: batch repeat: 30 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination x repeat:30 = 30 simulations. Independent invocation 20 of 20.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario1i_ensemble_20.csv";
    }
}

/*
 * SCENARIO 2 — Improved runs
 * "Based on knowledge gained from previous random runs, weights and values ... will be set
 *  to prior identified successful or interesting value ranges."
 * The levels 0.5, 1.0 and 1.5 are a simple symmetric range around the default weight.
 *
 * SPLIT INTO 9 FULLY SINGLE-COMBO EXPERIMENTS (v2.10): the 3-chunk version (90 sims each,
 * split by prob_cost only, still sweeping in_know within each chunk) was checked against real
 * data and still showed severe within-run degradation (creation-order vs completion-cycle
 * correlation of -0.90 to -0.93 within every isolated parameter level) -- smaller total sims per
 * chunk than Scenario 3's chunks, which came back clean, so total-sims-per-launch alone doesn't
 * fully explain it. Rather than keep spending run time on more diagnostics, matched this to the
 * ONE pattern that has been clean in every check so far: Scenario 6's fully single-combo,
 * single-parameter-varying launches (30-60 sims, nothing else swept within the same launch).
 * Each of the 9 combinations below is now its own standalone experiment: repeat:100 = 100
 * simulations (repeat:30 before v2.15), both weights fixed, nothing swept within the launch at all. Run all nine,
 * concatenate for the full 3x3 picture. More launches to click through, but each one is real,
 * usable data rather than another round of "does this configuration also leak" testing.
 */

experiment Scenario_2_ProbCost0_5_InKnow0_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [0.5];
    parameter "Knowledge desire weight" var: override_d_in_know among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost0_5_inknow0_5.csv";
    }
}

experiment Scenario_2_ProbCost0_5_InKnow1_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [0.5];
    parameter "Knowledge desire weight" var: override_d_in_know among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost0_5_inknow1_0.csv";
    }
}

experiment Scenario_2_ProbCost0_5_InKnow1_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [0.5];
    parameter "Knowledge desire weight" var: override_d_in_know among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost0_5_inknow1_5.csv";
    }
}

experiment Scenario_2_ProbCost1_0_InKnow0_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [1.0];
    parameter "Knowledge desire weight" var: override_d_in_know among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost1_0_inknow0_5.csv";
    }
}

experiment Scenario_2_ProbCost1_0_InKnow1_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [1.0];
    parameter "Knowledge desire weight" var: override_d_in_know among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost1_0_inknow1_0.csv";
    }
}

experiment Scenario_2_ProbCost1_0_InKnow1_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [1.0];
    parameter "Knowledge desire weight" var: override_d_in_know among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost1_0_inknow1_5.csv";
    }
}

experiment Scenario_2_ProbCost1_5_InKnow0_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [1.5];
    parameter "Knowledge desire weight" var: override_d_in_know among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost1_5_inknow0_5.csv";
    }
}

experiment Scenario_2_ProbCost1_5_InKnow1_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [1.5];
    parameter "Knowledge desire weight" var: override_d_in_know among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost1_5_inknow1_0.csv";
    }
}

experiment Scenario_2_ProbCost1_5_InKnow1_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (both weights fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-cost desire weight" var: override_d_prob_cost among: [1.5];
    parameter "Knowledge desire weight" var: override_d_in_know among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario2_probcost1_5_inknow1_5.csv";
    }
}


/*
 * SCENARIO 3 — Governmental influence (financial + legal)
 * Now driven by the restored Eq.34/35/38 pathways instead of a crude multiplier:
 *  - gov_subsidy_amount injects real funds via fin_matching (Eq.35, funds), simulating a
 *    direct government subsidy/grant matched against internal resources.
 *  - gov_desire_weight_govfin / gov_desire_weight_govleg independently tune how strongly
 *    financial incentive vs. legal mandate move desire_adopt (Eq.38) -- these were previously
 *    impossible to separate because the code had collapsed them into one shared weight.
 * Still simplified vs. the concept paper's single central "government agent with a social
 * link to everyone" -- these are applied uniformly to all agents rather than propagated
 * through an explicit link. Since v2.23 gov_fin and gov_leg blend a common government signal with
 * each organisation's own variation, by type.
 *
 * SPLIT INTO 3 CHUNKS (v2.9): this is the experiment that actually surfaced the within-run
 * degradation problem -- a single 12-combo x repeat:30 = 360-sim launch showed a baseline mean of
 * ~1200-1840 cycles (vs. ~68-245 in isolated/small-batch runs) and a near-perfect negative
 * correlation between creation order and completion time. Splitting by gov_subsidy_amount's 3
 * levels keeps each launch to 4 combos (repeat:30 then, repeat:100 since v2.15). Run all three, concatenate for the
 * full 12-combo picture. Any earlier Scenario 3 result predating this split should be treated as
 * unreliable, including the "clean monotonic government effect" that looked convincing before the
 * degradation was found -- re-collect before trusting it.
 */
experiment Scenario_3A_GovernmentInfluence_Subsidy0_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 2x2=4 combinations (govfin x govleg sweep, subsidy fixed at 0.0) x repeat:100 = 400 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Financial-incentive desire weight" var: gov_desire_weight_govfin among: [1.0, 2.0];
    parameter "Legal-mandate desire weight" var: gov_desire_weight_govleg among: [1.0, 2.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario3a_government_influence_subsidy0_0.csv";
    }
}
experiment Scenario_3B_GovernmentInfluence_Subsidy0_5 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 2x2=4 combinations (govfin x govleg sweep, subsidy fixed at 0.5) x repeat:100 = 400 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.5];
    parameter "Financial-incentive desire weight" var: gov_desire_weight_govfin among: [1.0, 2.0];
    parameter "Legal-mandate desire weight" var: gov_desire_weight_govleg among: [1.0, 2.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario3b_government_influence_subsidy0_5.csv";
    }
}
experiment Scenario_3C_GovernmentInfluence_Subsidy1_0 type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 2x2=4 combinations (govfin x govleg sweep, subsidy fixed at 1.0) x repeat:100 = 400 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Financial-incentive desire weight" var: gov_desire_weight_govfin among: [1.0, 2.0];
    parameter "Legal-mandate desire weight" var: gov_desire_weight_govleg among: [1.0, 2.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario3c_government_influence_subsidy1_0.csv";
    }
}

/*
 * SCENARIO 4 — Top-down influence by companies
 * "One or few big companies with a positive social link to multiple agents ... can spread
 *  information and influence adoption decisions."
 * Implemented via scenario_topdown: at init, a small number of `enterprise` agents are
 * pushed toward near-maximal internal factors (emp/man/in_res/ra = 0.9; the in_know value set
 * at init is replaced at the first update), which clears their inertia fast and — via the existing outdegree/pressure mechanic — raises
 * pre_mar for everyone once they adopt. This approximates the paper's intent using the
 * mechanics already in the model rather than adding new social-link machinery.
 */
experiment Scenario_4_TopDownInfluence type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 5 combinations x repeat:100 = 500 simulations total.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Number of top-down hub companies" var: nb_topdown_hubs among: [1, 2, 3, 4, 5];
    init {
        enable_link_visualization <- false;
        scenario_topdown <- true;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario4_topdown_influence.csv";
    }
}

/*
 * SCENARIO 5 — Bottom-up influence by companies
 * "Multiple adoption-interested companies try to influence more complex organisations ...
 *  small companies characterised with high values in internal factors."
 * Implemented via scenario_bottomup: a configurable share of business_small/startup_it
 * agents are initialised with high internal-factor values to represent early, motivated
 * adopters generating market pressure from the bottom.
 */
experiment Scenario_5_BottomUpInfluence type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 4 combinations x repeat:100 = 400 simulations total.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Share of eager small adopters" var: bottomup_eager_share among: [0.2, 0.4, 0.6, 0.8];
    init {
        enable_link_visualization <- false;
        scenario_bottomup <- true;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario5_bottomup_influence.csv";
    }
}

/*
 * Not in the concept/realising papers — identifies which factor in desire_adopt (Eq.38) the
 * diffusion speed is most sensitive to, before spending compute on a full scenario matrix.
 *
 * SPLIT INTO 27 FULLY SINGLE-COMBO EXPERIMENTS (v2.11): the original 6A-6I design (3 levels
 * swept within one launch each) turned out to make the results IMPOSSIBLE to validly correct for
 * the within-batch drift found across every experiment in this suite -- position and parameter
 * level are confounded when a launch sweeps multiple levels in sequence (GAMA processes them in
 * blocks, not interleaved), so no regression can cleanly separate "genuine parameter effect" from
 * "this level happened to run later in the sequence." Each weight now gets 3 standalone
 * experiments (one per level, repeat:150 since v2.15, nothing else varying within the launch) --
 * this is the structure that DOES allow a valid within-launch drift correction (fit cycle ~
 * creation_order per launch, use the intercept as the drift-corrected estimate), same as what
 * worked for Scenario 2's data. All 27 default to the SAME baseline (every other weight = 1.0)
 * except the one being swept, so the "*_1_0" (1.0-level) launch of any of the nine is the
 * Scenario 1 baseline point.
 * NOTE: GAMA also supports proper global sensitivity methods (`method: morris` / `method: sobol`)
 * on the same parameters for variance-based sensitivity indices instead of an OFAT screen. The article
 * varies all nine weights and C jointly with a Latin hypercube instead (V236_LHS_*).
 */

experiment Scenario_6A_Sensitivity_prob_cost_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Cost/funds weight (d_prob_cost)" var: override_d_prob_cost among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6a_sensitivity_prob_cost_0_5.csv";
    }
}

experiment Scenario_6A_Sensitivity_prob_cost_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Cost/funds weight (d_prob_cost)" var: override_d_prob_cost among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6a_sensitivity_prob_cost_1_0.csv";
    }
}

experiment Scenario_6A_Sensitivity_prob_cost_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Cost/funds weight (d_prob_cost)" var: override_d_prob_cost among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6a_sensitivity_prob_cost_1_5.csv";
    }
}

experiment Scenario_6B_Sensitivity_in_know_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Knowledge weight (d_in_know)" var: override_d_in_know among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6b_sensitivity_in_know_0_5.csv";
    }
}

experiment Scenario_6B_Sensitivity_in_know_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Knowledge weight (d_in_know)" var: override_d_in_know among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6b_sensitivity_in_know_1_0.csv";
    }
}

experiment Scenario_6B_Sensitivity_in_know_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Knowledge weight (d_in_know)" var: override_d_in_know among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6b_sensitivity_in_know_1_5.csv";
    }
}

experiment Scenario_6C_Sensitivity_precus_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Customer-pressure weight (d_precus)" var: override_d_precus among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6c_sensitivity_precus_0_5.csv";
    }
}

experiment Scenario_6C_Sensitivity_precus_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Customer-pressure weight (d_precus)" var: override_d_precus among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6c_sensitivity_precus_1_0.csv";
    }
}

experiment Scenario_6C_Sensitivity_precus_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Customer-pressure weight (d_precus)" var: override_d_precus among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6c_sensitivity_precus_1_5.csv";
    }
}

experiment Scenario_6D_Sensitivity_premar_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Market-pressure weight (d_premar)" var: override_d_premar among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6d_sensitivity_premar_0_5.csv";
    }
}

experiment Scenario_6D_Sensitivity_premar_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Market-pressure weight (d_premar)" var: override_d_premar among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6d_sensitivity_premar_1_0.csv";
    }
}

experiment Scenario_6D_Sensitivity_premar_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Market-pressure weight (d_premar)" var: override_d_premar among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6d_sensitivity_premar_1_5.csv";
    }
}

experiment Scenario_6E_Sensitivity_com_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Social-link weight (d_com)" var: override_d_com among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6e_sensitivity_com_0_5.csv";
    }
}

experiment Scenario_6E_Sensitivity_com_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Social-link weight (d_com)" var: override_d_com among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6e_sensitivity_com_1_0.csv";
    }
}

experiment Scenario_6E_Sensitivity_com_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Social-link weight (d_com)" var: override_d_com among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6e_sensitivity_com_1_5.csv";
    }
}

experiment Scenario_6F_Sensitivity_man_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Management weight (d_man)" var: override_d_man among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6f_sensitivity_man_0_5.csv";
    }
}

experiment Scenario_6F_Sensitivity_man_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Management weight (d_man)" var: override_d_man among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6f_sensitivity_man_1_0.csv";
    }
}

experiment Scenario_6F_Sensitivity_man_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Management weight (d_man)" var: override_d_man among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6f_sensitivity_man_1_5.csv";
    }
}

experiment Scenario_6G_Sensitivity_emp_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Employee weight (d_emp)" var: override_d_emp among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6g_sensitivity_emp_0_5.csv";
    }
}

experiment Scenario_6G_Sensitivity_emp_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Employee weight (d_emp)" var: override_d_emp among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6g_sensitivity_emp_1_0.csv";
    }
}

experiment Scenario_6G_Sensitivity_emp_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Employee weight (d_emp)" var: override_d_emp among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6g_sensitivity_emp_1_5.csv";
    }
}

experiment Scenario_6H_Sensitivity_govfin_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-incentive weight (d_govfin)" var: gov_desire_weight_govfin among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6h_sensitivity_govfin_0_5.csv";
    }
}

experiment Scenario_6H_Sensitivity_govfin_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-incentive weight (d_govfin)" var: gov_desire_weight_govfin among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6h_sensitivity_govfin_1_0.csv";
    }
}

experiment Scenario_6H_Sensitivity_govfin_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Financial-incentive weight (d_govfin)" var: gov_desire_weight_govfin among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6h_sensitivity_govfin_1_5.csv";
    }
}

experiment Scenario_6I_Sensitivity_govleg_0_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 0.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Legal-mandate weight (d_govleg)" var: gov_desire_weight_govleg among: [0.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6i_sensitivity_govleg_0_5.csv";
    }
}

experiment Scenario_6I_Sensitivity_govleg_1_0 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.0) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Legal-mandate weight (d_govleg)" var: gov_desire_weight_govleg among: [1.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6i_sensitivity_govleg_1_0.csv";
    }
}

experiment Scenario_6I_Sensitivity_govleg_1_5 type: batch repeat: 150 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (weight fixed at 1.5) x repeat:150 = 150 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Legal-mandate weight (d_govleg)" var: gov_desire_weight_govleg among: [1.5];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        trajectory_output_path <- model_version + "_scenario6i_sensitivity_govleg_1_5.csv";
    }
}


/*
 * SCENARIO 7 — Government x Top-down / Bottom-up interaction
 * Not in the concept/realising papers — tests whether government intervention (subsidy/mandate)
 * has a different effect depending on whether diffusion is already being driven by a market-leading
 * hub (top-down) or by many motivated small adopters (bottom-up). This is the interaction-effects
 * angle discussed for the paper: does government support matter more, less, or the same when one
 * of the organic diffusion mechanisms is already active?
 *
 * SPLIT INTO 16 FULLY SINGLE-COMBO EXPERIMENTS (v2.10): applying the same correction as Scenario
 * 2 pre-emptively, without waiting to find out the 4-chunk version (80 sims each) also leaks --
 * the safest pattern confirmed clean so far is fully single-combo, nothing swept within one
 * launch. Each of the 16 combinations below is its own standalone experiment: repeat:100 = 100
 * simulations (repeat:20 before v2.15), every parameter fixed, nothing varying within the launch. Run all sixteen,
 * concatenate for the full 2x2x2x2 picture.
 */

experiment Scenario_7_Subsidy0_0_Govleg1_0_TopdownOff_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg1_0_topdownoff_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy0_0_Govleg1_0_TopdownOff_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg1_0_topdownoff_bottomupon.csv";
    }
}

experiment Scenario_7_Subsidy0_0_Govleg1_0_TopdownOn_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg1_0_topdownon_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy0_0_Govleg1_0_TopdownOn_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg1_0_topdownon_bottomupon.csv";
    }
}

experiment Scenario_7_Subsidy0_0_Govleg2_0_TopdownOff_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg2_0_topdownoff_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy0_0_Govleg2_0_TopdownOff_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg2_0_topdownoff_bottomupon.csv";
    }
}

experiment Scenario_7_Subsidy0_0_Govleg2_0_TopdownOn_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg2_0_topdownon_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy0_0_Govleg2_0_TopdownOn_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [0.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy0_0_govleg2_0_topdownon_bottomupon.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg1_0_TopdownOff_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg1_0_topdownoff_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg1_0_TopdownOff_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg1_0_topdownoff_bottomupon.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg1_0_TopdownOn_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg1_0_topdownon_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg1_0_TopdownOn_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [1.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg1_0_topdownon_bottomupon.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg2_0_TopdownOff_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg2_0_topdownoff_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg2_0_TopdownOff_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [false];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg2_0_topdownoff_bottomupon.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg2_0_TopdownOn_BottomupOff type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [false];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg2_0_topdownon_bottomupoff.csv";
    }
}

experiment Scenario_7_Subsidy1_0_Govleg2_0_TopdownOn_BottomupOn type: batch repeat: 100 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    // 1 combination (all four parameters fixed) x repeat:100 = 100 simulations.
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Government subsidy amount (fin_matching)" var: gov_subsidy_amount among: [1.0];
    parameter "Government legal-mandate weight" var: gov_desire_weight_govleg among: [2.0];
    parameter "Top-down scenario active" var: scenario_topdown among: [true];
    parameter "Bottom-up scenario active" var: scenario_bottomup among: [true];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        legal_stringency <- gov_subsidy_amount;
        trajectory_output_path <- model_version + "_scenario7_subsidy1_0_govleg2_0_topdownon_bottomupon.csv";
    }
}


/*
 * =====================================================================================
 *  INDEPENDENCE DIAGNOSTICS (v2.29)
 *  Baseline conditions throughout (no interventions, default C = 3.0, 60 agents).
 *  Diag_1: one replicate per experiment, meant to be launched as many separate headless
 *          processes; all launches append to the same output files (one row per process).
 *  Diag_2: six launches of 20 replicates each, replicates run one after another (parallel: false).
 *  Diag_3: six launches of 20 replicates each, default parallelism (control for Diag_2).
 *  If replicates cluster by launch in Diag_3 but not in Diag_2, concurrent execution inside a
 *  launch is implicated. If both cluster, something set once per experiment launch is.
 *  Diag_1 gives the outcome distribution under fully independent processes.
 * =====================================================================================
 */

experiment Diag_1_SingleRun type: batch repeat: 1 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag1_single.csv";
    }
}

experiment Diag_2_Sequential_01 type: batch repeat: 20 parallel: false until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag2_sequential_01.csv";
    }
}

experiment Diag_2_Sequential_02 type: batch repeat: 20 parallel: false until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag2_sequential_02.csv";
    }
}

experiment Diag_2_Sequential_03 type: batch repeat: 20 parallel: false until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag2_sequential_03.csv";
    }
}

experiment Diag_2_Sequential_04 type: batch repeat: 20 parallel: false until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag2_sequential_04.csv";
    }
}

experiment Diag_2_Sequential_05 type: batch repeat: 20 parallel: false until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag2_sequential_05.csv";
    }
}

experiment Diag_2_Sequential_06 type: batch repeat: 20 parallel: false until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag2_sequential_06.csv";
    }
}

experiment Diag_3_Parallel_01 type: batch repeat: 20 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag3_parallel_01.csv";
    }
}

experiment Diag_3_Parallel_02 type: batch repeat: 20 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag3_parallel_02.csv";
    }
}

experiment Diag_3_Parallel_03 type: batch repeat: 20 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag3_parallel_03.csv";
    }
}

experiment Diag_3_Parallel_04 type: batch repeat: 20 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag3_parallel_04.csv";
    }
}

experiment Diag_3_Parallel_05 type: batch repeat: 20 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag3_parallel_05.csv";
    }
}

experiment Diag_3_Parallel_06 type: batch repeat: 20 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        trajectory_output_path <- model_version + "_diag3_parallel_06.csv";
    }
}


/*
 * =====================================================================================
 *  V236 EXPERIMENTS: worlds x scenarios x runs (the experiments behind the article)
 *  World seeds fix the starting population; run seeds are common to all scenarios, so every scenario
 *  is compared with the baseline inside the same worlds. One launch covers 10 worlds with 10 runs each
 *  (100 runs), which keeps launches small (see v2.9). Names end in the worlds covered.
 *    main  V236_<scenario>_W01_10 ... W21_30     core scenarios and policy variants, s = 0
 *    ext   V236_<scenario>_W31_40 ... W51_60     the core scenarios on 30 further worlds, and
 *          V236_Scale4_*                         120 organisations
 *    sens  V236_Sens_<weight>_050 / _150         one desire weight at a time
 *    cap   V236_Cap<s x 100>_*                   capacity spread s, with organisation logs
 *    lhs   V236_LHS_*                            40 joint parameter sets, uniform and SME-only support
 *  Settings are those of the V232 to V235 experiments of the same name (see the version log).
 * =====================================================================================
 */
experiment V236_Baseline_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_baseline_w01_10.csv";
    }
}

experiment V236_GovUniform_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_w01_10.csv";
    }
}

experiment V236_GovSME_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_w01_10.csv";
    }
}

experiment V236_TopDown_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "topdown";
        scenario_topdown <- true;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_topdown_w01_10.csv";
    }
}

experiment V236_BottomUp_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "bottomup";
        scenario_bottomup <- true;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_bottomup_w01_10.csv";
    }
}

experiment V236_InertiaBureaucracy_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_bureaucracy";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 15.0;
        starting_inertia_sme <- 5.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_inertia_bureaucracy_w01_10.csv";
    }
}

experiment V236_InertiaResourceBuffer_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_resourcebuffer";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_inertia_resourcebuffer_w01_10.csv";
    }
}

experiment V236_Baseline_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_baseline_w11_20.csv";
    }
}

experiment V236_GovUniform_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_w11_20.csv";
    }
}

experiment V236_GovSME_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_w11_20.csv";
    }
}

experiment V236_TopDown_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "topdown";
        scenario_topdown <- true;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_topdown_w11_20.csv";
    }
}

experiment V236_BottomUp_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "bottomup";
        scenario_bottomup <- true;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_bottomup_w11_20.csv";
    }
}

experiment V236_InertiaBureaucracy_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_bureaucracy";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 15.0;
        starting_inertia_sme <- 5.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_inertia_bureaucracy_w11_20.csv";
    }
}

experiment V236_InertiaResourceBuffer_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_resourcebuffer";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_inertia_resourcebuffer_w11_20.csv";
    }
}

experiment V236_Baseline_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_baseline_w21_30.csv";
    }
}

experiment V236_GovUniform_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_w21_30.csv";
    }
}

experiment V236_GovSME_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_w21_30.csv";
    }
}

experiment V236_TopDown_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "topdown";
        scenario_topdown <- true;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_topdown_w21_30.csv";
    }
}

experiment V236_BottomUp_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "bottomup";
        scenario_bottomup <- true;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_bottomup_w21_30.csv";
    }
}

experiment V236_InertiaBureaucracy_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_bureaucracy";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 15.0;
        starting_inertia_sme <- 5.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_inertia_bureaucracy_w21_30.csv";
    }
}

experiment V236_InertiaResourceBuffer_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_resourcebuffer";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_inertia_resourcebuffer_w21_30.csv";
    }
}

experiment V236_Baseline_C15_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline_c15";
        desire_adopt_constant <- 1.5;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_baseline_c15_w01_10.csv";
    }
}

experiment V236_GovUniform_B025_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_b025";
        gov_budget_per_org <- 0.25;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_b025_w01_10.csv";
    }
}

experiment V236_GovUniform_B100_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_b100";
        gov_budget_per_org <- 1.0;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_b100_w01_10.csv";
    }
}

experiment V236_GovSME_B025_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_b025";
        gov_budget_per_org <- 0.25;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_b025_w01_10.csv";
    }
}

experiment V236_GovSME_B100_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_b100";
        gov_budget_per_org <- 1.0;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_b100_w01_10.csv";
    }
}

experiment V236_GovUniform_RB_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_rb";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_rb_w01_10.csv";
    }
}

experiment V236_GovSME_RB_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_rb";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_rb_w01_10.csv";
    }
}

experiment V236_Baseline_C15_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline_c15";
        desire_adopt_constant <- 1.5;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_baseline_c15_w11_20.csv";
    }
}

experiment V236_GovUniform_B025_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_b025";
        gov_budget_per_org <- 0.25;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_b025_w11_20.csv";
    }
}

experiment V236_GovUniform_B100_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_b100";
        gov_budget_per_org <- 1.0;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_b100_w11_20.csv";
    }
}

experiment V236_GovSME_B025_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_b025";
        gov_budget_per_org <- 0.25;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_b025_w11_20.csv";
    }
}

experiment V236_GovSME_B100_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_b100";
        gov_budget_per_org <- 1.0;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_b100_w11_20.csv";
    }
}

experiment V236_GovUniform_RB_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_rb";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_rb_w11_20.csv";
    }
}

experiment V236_GovSME_RB_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_rb";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_rb_w11_20.csv";
    }
}

experiment V236_Baseline_C15_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline_c15";
        desire_adopt_constant <- 1.5;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_baseline_c15_w21_30.csv";
    }
}

experiment V236_GovUniform_B025_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_b025";
        gov_budget_per_org <- 0.25;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_b025_w21_30.csv";
    }
}

experiment V236_GovUniform_B100_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_b100";
        gov_budget_per_org <- 1.0;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_b100_w21_30.csv";
    }
}

experiment V236_GovSME_B025_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_b025";
        gov_budget_per_org <- 0.25;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_b025_w21_30.csv";
    }
}

experiment V236_GovSME_B100_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_b100";
        gov_budget_per_org <- 1.0;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_b100_w21_30.csv";
    }
}

experiment V236_GovUniform_RB_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform_rb";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_uniform_rb_w21_30.csv";
    }
}

experiment V236_GovSME_RB_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme_rb";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_main/" + model_version + "_gov_sme_rb_w21_30.csv";
    }
}

experiment V236_W60_Baseline_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_baseline_w31_40.csv";
    }
}

experiment V236_W60_GovUniform_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_gov_uniform_w31_40.csv";
    }
}

experiment V236_W60_GovSME_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_gov_sme_w31_40.csv";
    }
}

experiment V236_W60_TopDown_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "topdown";
        scenario_topdown <- true;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_topdown_w31_40.csv";
    }
}

experiment V236_W60_BottomUp_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "bottomup";
        scenario_bottomup <- true;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_bottomup_w31_40.csv";
    }
}

experiment V236_W60_InertiaBureaucracy_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_bureaucracy";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 15.0;
        starting_inertia_sme <- 5.0;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_inertia_bureaucracy_w31_40.csv";
    }
}

experiment V236_W60_InertiaResourceBuffer_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_resourcebuffer";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_inertia_resourcebuffer_w31_40.csv";
    }
}

experiment V236_W60_Baseline_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_baseline_w41_50.csv";
    }
}

experiment V236_W60_GovUniform_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_gov_uniform_w41_50.csv";
    }
}

experiment V236_W60_GovSME_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_gov_sme_w41_50.csv";
    }
}

experiment V236_W60_TopDown_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "topdown";
        scenario_topdown <- true;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_topdown_w41_50.csv";
    }
}

experiment V236_W60_BottomUp_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "bottomup";
        scenario_bottomup <- true;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_bottomup_w41_50.csv";
    }
}

experiment V236_W60_InertiaBureaucracy_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_bureaucracy";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 15.0;
        starting_inertia_sme <- 5.0;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_inertia_bureaucracy_w41_50.csv";
    }
}

experiment V236_W60_InertiaResourceBuffer_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_resourcebuffer";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_inertia_resourcebuffer_w41_50.csv";
    }
}

experiment V236_W60_Baseline_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "baseline";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_baseline_w51_60.csv";
    }
}

experiment V236_W60_GovUniform_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_gov_uniform_w51_60.csv";
    }
}

experiment V236_W60_GovSME_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_gov_sme_w51_60.csv";
    }
}

experiment V236_W60_TopDown_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "topdown";
        scenario_topdown <- true;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_topdown_w51_60.csv";
    }
}

experiment V236_W60_BottomUp_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "bottomup";
        scenario_bottomup <- true;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_bottomup_w51_60.csv";
    }
}

experiment V236_W60_InertiaBureaucracy_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_bureaucracy";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 15.0;
        starting_inertia_sme <- 5.0;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_inertia_bureaucracy_w51_60.csv";
    }
}

experiment V236_W60_InertiaResourceBuffer_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "inertia_resourcebuffer";
        randomize_starting_inertia <- true;
        differentiate_inertia_by_type <- true;
        starting_inertia_large <- 5.0;
        starting_inertia_sme <- 15.0;
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_inertia_resourcebuffer_w51_60.csv";
    }
}

experiment V236_Scale4_Baseline_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 4;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "scale4_baseline";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_scale4_baseline_w01_10.csv";
    }
}

experiment V236_Scale4_GovSME_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 4;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "scale4_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_scale4_gov_sme_w01_10.csv";
    }
}

experiment V236_Scale4_Baseline_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 4;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "scale4_baseline";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_scale4_baseline_w11_20.csv";
    }
}

experiment V236_Scale4_GovSME_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 4;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "scale4_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_scale4_gov_sme_w11_20.csv";
    }
}

experiment V236_Scale4_Baseline_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 4;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "scale4_baseline";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_scale4_baseline_w21_30.csv";
    }
}

experiment V236_Scale4_GovSME_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 4;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "scale4_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_ext/" + model_version + "_scale4_gov_sme_w21_30.csv";
    }
}

experiment V236_Sens_prob_cost_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_prob_cost_050";
        override_d_prob_cost <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_prob_cost_050_w01_10.csv";
    }
}

experiment V236_Sens_prob_cost_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_prob_cost_150";
        override_d_prob_cost <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_prob_cost_150_w01_10.csv";
    }
}

experiment V236_Sens_in_know_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_in_know_050";
        override_d_in_know <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_in_know_050_w01_10.csv";
    }
}

experiment V236_Sens_in_know_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_in_know_150";
        override_d_in_know <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_in_know_150_w01_10.csv";
    }
}

experiment V236_Sens_precus_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_precus_050";
        override_d_precus <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_precus_050_w01_10.csv";
    }
}

experiment V236_Sens_precus_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_precus_150";
        override_d_precus <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_precus_150_w01_10.csv";
    }
}

experiment V236_Sens_premar_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_premar_050";
        override_d_premar <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_premar_050_w01_10.csv";
    }
}

experiment V236_Sens_premar_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_premar_150";
        override_d_premar <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_premar_150_w01_10.csv";
    }
}

experiment V236_Sens_com_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_com_050";
        override_d_com <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_com_050_w01_10.csv";
    }
}

experiment V236_Sens_com_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_com_150";
        override_d_com <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_com_150_w01_10.csv";
    }
}

experiment V236_Sens_man_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_man_050";
        override_d_man <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_man_050_w01_10.csv";
    }
}

experiment V236_Sens_man_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_man_150";
        override_d_man <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_man_150_w01_10.csv";
    }
}

experiment V236_Sens_emp_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_emp_050";
        override_d_emp <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_emp_050_w01_10.csv";
    }
}

experiment V236_Sens_emp_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_emp_150";
        override_d_emp <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_emp_150_w01_10.csv";
    }
}

experiment V236_Sens_govfin_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govfin_050";
        gov_desire_weight_govfin <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govfin_050_w01_10.csv";
    }
}

experiment V236_Sens_govfin_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govfin_150";
        gov_desire_weight_govfin <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govfin_150_w01_10.csv";
    }
}

experiment V236_Sens_govleg_050_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govleg_050";
        gov_desire_weight_govleg <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govleg_050_w01_10.csv";
    }
}

experiment V236_Sens_govleg_150_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govleg_150";
        gov_desire_weight_govleg <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govleg_150_w01_10.csv";
    }
}

experiment V236_Sens_prob_cost_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_prob_cost_050";
        override_d_prob_cost <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_prob_cost_050_w11_20.csv";
    }
}

experiment V236_Sens_prob_cost_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_prob_cost_150";
        override_d_prob_cost <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_prob_cost_150_w11_20.csv";
    }
}

experiment V236_Sens_in_know_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_in_know_050";
        override_d_in_know <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_in_know_050_w11_20.csv";
    }
}

experiment V236_Sens_in_know_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_in_know_150";
        override_d_in_know <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_in_know_150_w11_20.csv";
    }
}

experiment V236_Sens_precus_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_precus_050";
        override_d_precus <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_precus_050_w11_20.csv";
    }
}

experiment V236_Sens_precus_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_precus_150";
        override_d_precus <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_precus_150_w11_20.csv";
    }
}

experiment V236_Sens_premar_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_premar_050";
        override_d_premar <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_premar_050_w11_20.csv";
    }
}

experiment V236_Sens_premar_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_premar_150";
        override_d_premar <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_premar_150_w11_20.csv";
    }
}

experiment V236_Sens_com_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_com_050";
        override_d_com <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_com_050_w11_20.csv";
    }
}

experiment V236_Sens_com_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_com_150";
        override_d_com <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_com_150_w11_20.csv";
    }
}

experiment V236_Sens_man_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_man_050";
        override_d_man <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_man_050_w11_20.csv";
    }
}

experiment V236_Sens_man_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_man_150";
        override_d_man <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_man_150_w11_20.csv";
    }
}

experiment V236_Sens_emp_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_emp_050";
        override_d_emp <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_emp_050_w11_20.csv";
    }
}

experiment V236_Sens_emp_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_emp_150";
        override_d_emp <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_emp_150_w11_20.csv";
    }
}

experiment V236_Sens_govfin_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govfin_050";
        gov_desire_weight_govfin <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govfin_050_w11_20.csv";
    }
}

experiment V236_Sens_govfin_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govfin_150";
        gov_desire_weight_govfin <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govfin_150_w11_20.csv";
    }
}

experiment V236_Sens_govleg_050_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govleg_050";
        gov_desire_weight_govleg <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govleg_050_w11_20.csv";
    }
}

experiment V236_Sens_govleg_150_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govleg_150";
        gov_desire_weight_govleg <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govleg_150_w11_20.csv";
    }
}

experiment V236_Sens_prob_cost_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_prob_cost_050";
        override_d_prob_cost <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_prob_cost_050_w21_30.csv";
    }
}

experiment V236_Sens_prob_cost_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_prob_cost_150";
        override_d_prob_cost <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_prob_cost_150_w21_30.csv";
    }
}

experiment V236_Sens_in_know_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_in_know_050";
        override_d_in_know <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_in_know_050_w21_30.csv";
    }
}

experiment V236_Sens_in_know_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_in_know_150";
        override_d_in_know <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_in_know_150_w21_30.csv";
    }
}

experiment V236_Sens_precus_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_precus_050";
        override_d_precus <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_precus_050_w21_30.csv";
    }
}

experiment V236_Sens_precus_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_precus_150";
        override_d_precus <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_precus_150_w21_30.csv";
    }
}

experiment V236_Sens_premar_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_premar_050";
        override_d_premar <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_premar_050_w21_30.csv";
    }
}

experiment V236_Sens_premar_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_premar_150";
        override_d_premar <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_premar_150_w21_30.csv";
    }
}

experiment V236_Sens_com_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_com_050";
        override_d_com <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_com_050_w21_30.csv";
    }
}

experiment V236_Sens_com_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_com_150";
        override_d_com <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_com_150_w21_30.csv";
    }
}

experiment V236_Sens_man_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_man_050";
        override_d_man <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_man_050_w21_30.csv";
    }
}

experiment V236_Sens_man_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_man_150";
        override_d_man <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_man_150_w21_30.csv";
    }
}

experiment V236_Sens_emp_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_emp_050";
        override_d_emp <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_emp_050_w21_30.csv";
    }
}

experiment V236_Sens_emp_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_emp_150";
        override_d_emp <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_emp_150_w21_30.csv";
    }
}

experiment V236_Sens_govfin_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govfin_050";
        gov_desire_weight_govfin <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govfin_050_w21_30.csv";
    }
}

experiment V236_Sens_govfin_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govfin_150";
        gov_desire_weight_govfin <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govfin_150_w21_30.csv";
    }
}

experiment V236_Sens_govleg_050_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govleg_050";
        gov_desire_weight_govleg <- 0.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govleg_050_w21_30.csv";
    }
}

experiment V236_Sens_govleg_150_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "sens_govleg_150";
        gov_desire_weight_govleg <- 1.5;
        trajectory_output_path <- "Results/2_36_sens/" + model_version + "_sens_govleg_150_w21_30.csv";
    }
}

/* Capacity-spread experiments (cap), see v2.35 note (2). */
experiment V236_Cap000_Baseline_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap000_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap000_baseline_w01_10.csv";
    }
}

experiment V236_Cap000_Baseline_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap000_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap000_baseline_w11_20.csv";
    }
}

experiment V236_Cap000_Baseline_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap000_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap000_baseline_w21_30.csv";
    }
}

experiment V236_Cap050_Baseline_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_baseline_w01_10.csv";
    }
}

experiment V236_Cap050_GovUniform_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_uniform_w01_10.csv";
    }
}

experiment V236_Cap050_GovSME_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_sme_w01_10.csv";
    }
}

experiment V236_Cap050_Baseline_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_baseline_w11_20.csv";
    }
}

experiment V236_Cap050_GovUniform_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_uniform_w11_20.csv";
    }
}

experiment V236_Cap050_GovSME_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_sme_w11_20.csv";
    }
}

experiment V236_Cap050_Baseline_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_baseline_w21_30.csv";
    }
}

experiment V236_Cap050_GovUniform_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_uniform_w21_30.csv";
    }
}

experiment V236_Cap050_GovSME_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_sme_w21_30.csv";
    }
}

experiment V236_Cap100_Baseline_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_baseline_w01_10.csv";
    }
}

experiment V236_Cap100_GovUniform_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_uniform_w01_10.csv";
    }
}

experiment V236_Cap100_GovSME_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_sme_w01_10.csv";
    }
}

experiment V236_Cap100_Baseline_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_baseline_w11_20.csv";
    }
}

experiment V236_Cap100_GovUniform_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_uniform_w11_20.csv";
    }
}

experiment V236_Cap100_GovSME_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_sme_w11_20.csv";
    }
}

experiment V236_Cap100_Baseline_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_baseline_w21_30.csv";
    }
}

experiment V236_Cap100_GovUniform_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_uniform_w21_30.csv";
    }
}

experiment V236_Cap100_GovSME_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_sme_w21_30.csv";
    }
}

experiment V236_Cap150_Baseline_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_baseline_w01_10.csv";
    }
}

experiment V236_Cap150_GovUniform_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_gov_uniform_w01_10.csv";
    }
}

experiment V236_Cap150_GovSME_W01_10 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_gov_sme_w01_10.csv";
    }
}

experiment V236_Cap150_Baseline_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_baseline_w11_20.csv";
    }
}

experiment V236_Cap150_GovUniform_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_gov_uniform_w11_20.csv";
    }
}

experiment V236_Cap150_GovSME_W11_20 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_gov_sme_w11_20.csv";
    }
}

experiment V236_Cap150_Baseline_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_baseline_w21_30.csv";
    }
}

experiment V236_Cap150_GovUniform_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_gov_uniform_w21_30.csv";
    }
}

experiment V236_Cap150_GovSME_W21_30 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.5;
    parameter "World seed" var: world_seed among: [21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap150_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap150_gov_sme_w21_30.csv";
    }
}

/* Capacity-spread replication on worlds 31-60 (cap), see v2.35 note (3). */
experiment V236_Cap050_W60_Baseline_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_baseline_w31_40.csv";
    }
}

experiment V236_Cap050_W60_GovUniform_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_uniform_w31_40.csv";
    }
}

experiment V236_Cap050_W60_GovSME_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_sme_w31_40.csv";
    }
}

experiment V236_Cap050_W60_Baseline_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_baseline_w41_50.csv";
    }
}

experiment V236_Cap050_W60_GovUniform_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_uniform_w41_50.csv";
    }
}

experiment V236_Cap050_W60_GovSME_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_sme_w41_50.csv";
    }
}

experiment V236_Cap050_W60_Baseline_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_baseline_w51_60.csv";
    }
}

experiment V236_Cap050_W60_GovUniform_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_uniform_w51_60.csv";
    }
}

experiment V236_Cap050_W60_GovSME_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.5;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap050_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap050_gov_sme_w51_60.csv";
    }
}

experiment V236_Cap100_W60_Baseline_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_baseline_w31_40.csv";
    }
}

experiment V236_Cap100_W60_GovUniform_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_uniform_w31_40.csv";
    }
}

experiment V236_Cap100_W60_GovSME_W31_40 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_sme_w31_40.csv";
    }
}

experiment V236_Cap100_W60_Baseline_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_baseline_w41_50.csv";
    }
}

experiment V236_Cap100_W60_GovUniform_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_uniform_w41_50.csv";
    }
}

experiment V236_Cap100_W60_GovSME_W41_50 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_sme_w41_50.csv";
    }
}

experiment V236_Cap100_W60_Baseline_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_baseline";
        log_org_detail <- true;
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_baseline_w51_60.csv";
    }
}

experiment V236_Cap100_W60_GovUniform_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_uniform";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_uniform_w51_60.csv";
    }
}

experiment V236_Cap100_W60_GovSME_W51_60 type: batch repeat: 10 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "World seed" var: world_seed among: [51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- true;
        scenario_label <- "cap100_gov_sme";
        log_org_detail <- true;
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_cap/" + model_version + "_cap100_gov_sme_w51_60.csv";
    }
}

/* Joint sensitivity of the policy ranking (lhs), see v2.36 note (2). */
experiment V236_LHS_G0_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [0, 1, 2, 3, 4];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g0_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G0_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [0, 1, 2, 3, 4];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g0_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G0_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [0, 1, 2, 3, 4];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g0_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G0_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [0, 1, 2, 3, 4];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g0_s100_gov_sme.csv";
    }
}

experiment V236_LHS_G1_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [5, 6, 7, 8, 9];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g1_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G1_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [5, 6, 7, 8, 9];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g1_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G1_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [5, 6, 7, 8, 9];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g1_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G1_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [5, 6, 7, 8, 9];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g1_s100_gov_sme.csv";
    }
}

experiment V236_LHS_G2_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [10, 11, 12, 13, 14];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g2_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G2_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [10, 11, 12, 13, 14];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g2_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G2_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [10, 11, 12, 13, 14];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g2_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G2_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [10, 11, 12, 13, 14];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g2_s100_gov_sme.csv";
    }
}

experiment V236_LHS_G3_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [15, 16, 17, 18, 19];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g3_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G3_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [15, 16, 17, 18, 19];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g3_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G3_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [15, 16, 17, 18, 19];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g3_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G3_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [15, 16, 17, 18, 19];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g3_s100_gov_sme.csv";
    }
}

experiment V236_LHS_G4_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [20, 21, 22, 23, 24];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g4_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G4_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [20, 21, 22, 23, 24];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g4_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G4_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [20, 21, 22, 23, 24];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g4_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G4_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [20, 21, 22, 23, 24];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g4_s100_gov_sme.csv";
    }
}

experiment V236_LHS_G5_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [25, 26, 27, 28, 29];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g5_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G5_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [25, 26, 27, 28, 29];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g5_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G5_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [25, 26, 27, 28, 29];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g5_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G5_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [25, 26, 27, 28, 29];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g5_s100_gov_sme.csv";
    }
}

experiment V236_LHS_G6_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [30, 31, 32, 33, 34];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g6_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G6_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [30, 31, 32, 33, 34];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g6_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G6_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [30, 31, 32, 33, 34];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g6_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G6_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [30, 31, 32, 33, 34];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g6_s100_gov_sme.csv";
    }
}

experiment V236_LHS_G7_S000_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [35, 36, 37, 38, 39];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g7_s000_gov_uniform.csv";
    }
}

experiment V236_LHS_G7_S000_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 0.0;
    parameter "LHS set" var: lhs_set among: [35, 36, 37, 38, 39];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s000_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g7_s000_gov_sme.csv";
    }
}

experiment V236_LHS_G7_S100_GovUniform type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [35, 36, 37, 38, 39];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_uniform";
        gov_budget_per_org <- 0.5;
        gov_target <- "uniform";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g7_s100_gov_uniform.csv";
    }
}

experiment V236_LHS_G7_S100_GovSME type: batch repeat: 5 until: (finished_adopting = organisations) or (cycle = max_cycle_safety_cap) {
    parameter "Agent count scale (30 x scale)" var: agent_count_scale init: 2;
    parameter "Capacity spread" var: capacity_spread init: 1.0;
    parameter "LHS set" var: lhs_set among: [35, 36, 37, 38, 39];
    parameter "World seed" var: world_seed among: [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0];
    init {
        enable_link_visualization <- false;
        is_batch <- true;
        rng <- "mersenne";
        log_init_snapshot <- false;
        scenario_label <- "lhs_s100_gov_sme";
        gov_budget_per_org <- 0.5;
        gov_target <- "sme";
        trajectory_output_path <- "Results/2_36_lhs/" + model_version + "_lhs_g7_s100_gov_sme.csv";
    }
}
