[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.23859765.svg)](https://doi.org/10.5281/zenodo.23859765)

# PQS-Gama-Simulation

Agent-based model (GAMA platform, BDI architecture) of the diffusion of post-quantum-safe (PQS)
encryption among organisations of different size, with a focus on small and medium-sized enterprises
(SMEs). It compares public support for all organisations with support for SMEs only. The model
implements and extends the concept by Schindler and Dubberstein (2023).

Current model version: **v2.36** (`models/bdi-hierarchy-reworked_v2.36.gaml`). The header of the model
file has an overview, the mapping of equation numbers and the full version history.

Earlier versions: v2.28 is available under the tag `v2.28`. Its results are superseded. The batches
of that version shared one starting population each, which was first read as path dependence, and its
resource update contained an error (see v2.29 to v2.34 in the version history).

## Requirements

- GAMA 2025.6.4 (other versions untested)
- The `includes/` folder of this repository (agent positions and icons)

## Repository structure

```
models/bdi-hierarchy-reworked_v2.36.gaml   the model with all experiments
models/plan_v236_*.xml                     203 headless plans, one per batch launch
models/run_v236.bat, run_launch.ps1        Windows launcher for the plans
includes/                                  shapefiles and icons
```

Keep the plans and the launcher in the same folder as the model.

## Running the model

**Interactive.** Import the project into GAMA and start one of the two GUI experiments:

- `Agent_Model`: one run with map, adoption curves and the drivers behind them. Starting population,
  support, seeding and inertia can be changed in the parameter view and take effect on reload.
- `Policy_Comparison`: no support, uniform support and SME-only support on the same starting
  population. With the default settings the three runs end after 188, 172 and 122 cycles.

**Batch (Windows).** Set `GAMA_HEADLESS` near the top of `models/run_v236.bat` to your
`gama-headless.bat` and run it from the `models` folder:

```
run_v236.bat cap
```

| Mode | Content | Launches | Runs | Duration (desktop PC) |
|---|---|---|---|---|
| `main` | core scenarios and policy variants, worlds 1-30 | 42 | 4,200 | 3-4 h |
| `ext` | core scenarios on worlds 31-60, 120 organisations | 27 | 2,700 | 3 h |
| `sens` | one decision weight at a time | 54 | 5,400 | 4-5 h |
| `cap` | size-dependent starting capacity | 48 | 4,800 | 4-5 h |
| `lhs` | 40 joint parameter sets (Latin hypercube) | 32 | 8,000 | 5-8 h |

Finished launches are skipped when a mode is started again. Some launches stop with a GAMA
concurrency error; the launcher repeats them once, and repeated launches give identical runs.

**A single plan** (any system):

```
gama-headless.bat <path>\models\plan_v236_baseline_w01_10.xml <output folder>
```

## Reproducibility

Every run is determined by its world seed (starting population) and its run seed
(world seed x 1000 + run index within the launch + 1). All scenarios use the same worlds and run seeds.

## Output files

Output goes to `models/Results/2_36_<mode>/`. Every launch writes, prefixed with `v2.36_<label>`:

| File | Content |
|---|---|
| `_group_milestones.csv` | cycle at which 5 to 100 % of SMEs and of large organisations had adopted, one row per run |
| `_milestones.csv` | the same for all organisations |
| `_finecurve.csv` | first cycle for every 1 % adoption step |
| `_init.csv` | group means of the starting attributes (not in mode `lhs`) |
| `_orgs_init.csv`, `_orgs_end.csv`, `_holdouts.csv` | one row per organisation (mode `cap` only) |
| `.csv` | trajectory every 5 cycles |

Take completion times from the milestone files: GAMA can continue a run for some cycles after its stop
condition, so the trajectory may go on after full adoption. Repeated header rows can occur and should
be removed when reading the files.

## Data and analysis

The simulation output of all 25,100 runs of v2.36 and of the earlier versions since v2.3, and the analysis
scripts, are archived on Zenodo:
https://doi.org/10.5281/zenodo.25521576

## Citation

Please cite the version you used. For v2.36 (metadata in `CITATION.cff`):

Dubberstein, D. (2026). PQS-Gama-Simulation: Agent-based model of the diffusion of post-quantum-safe encryption
(Version v2.36) [Computer software]. Zenodo. https://doi.org/10.5281/zenodo.25521468

The DOI at the top of this page covers all versions and leads to the latest one.

Concept: Schindler, P., & Dubberstein, D. (2023). Concept of an agent-based simulation of the spread of
quantum computer-safe encryption measures. In Proceedings of the 15th International Conference on
Humanities, Psychology and Social Sciences. https://doi.org/10.33422/15th.hpsconf.2023.05.103

## Licence

The code is released under the MIT licence (see `LICENSE`). The icons in `includes/Icons/` come from
www.flaticon.com and are not covered by it; they remain under Flaticon's licence.
