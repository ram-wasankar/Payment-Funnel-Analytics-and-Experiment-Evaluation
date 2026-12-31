# Payment Funnel Analytics and Experiment Evaluation

This project simulates a checkout funnel and tests a change to payment retry behavior. PostgreSQL queries count checkouts through authorization, retries, capture, and refunds. Python estimates the treatment effect and checks whether refunds stayed within the rollout margin.

## Experiment result

The dataset contains 8,000 synthetic customers and 30,397 events. The generator raises retry uptake after an initial decline from 30% in control to 65% in treatment.

| Metric | Result |
| --- | ---: |
| Conversion, control | 76.47% |
| Conversion, treatment | 79.83% |
| Conversion lift (95% CI) | +3.36 pp [1.55, 5.17] |
| Regression-adjusted conversion lift | +3.11 pp |
| Upper end of the 95% CI for refund lift | +0.92 pp |
| Allowed refund deterioration | +0.50 pp |

The experiment keeps the control retry policy because the refund guardrail failed. The observed refund lift can be below the margin and still fail this check. Conversion improved by 3.36 pp, but the refund interval’s upper bound exceeded the allowed increase by 0.42 pp (0.92 − 0.50). All lifts and the guardrail margin in the table are expressed in percentage points (pp). See the [results](results/RESULTS.md) for the denominators and [methods](METHODS.md) for the statistical plan.

![Payment funnel and experiment results](results/dashboard.svg)

## Reproduce the run

The pipeline overwrites generated files in `data/` and `results/`. Use a separate checkout to keep the recorded artifacts intact.

Requires Python 3.11+. From the repository root:

```sh
python -m pip install -r requirements.txt
python -m src.generate
python -m src.analyze
python -m src.report
python -m unittest discover -s tests -v
```

`src.generate` writes `data/customers.csv` and `data/events.csv`. `src.analyze` writes the checkout facts, cohort and segment CSVs, and [metrics with input hashes](results/metrics.json). `src.report` uses those analysis outputs to render the [dashboard preview](results/dashboard.svg) and [results report](results/RESULTS.md).

## Run the SQL in PostgreSQL

1. Create an empty PostgreSQL database and set `DATABASE_URL` to its connection URL.
2. From the repository root, check for `data/customers.csv` and `data/events.csv`. If either is missing, run `python -m src.generate` to regenerate the pair.
 The PostgreSQL import does not require the Python analysis or report steps. From the same directory, run:

```sh
: "${DATABASE_URL:?Set DATABASE_URL to the empty PostgreSQL database first}"
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/schema.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -c "\copy customers FROM 'data/customers.csv' CSV HEADER"
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -c "\copy events FROM 'data/events.csv' CSV HEADER"
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/funnel.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/cohorts.sql
```

If `\copy` reports a missing file, check that both CSVs exist under `data/` on the machine running `psql`. The paths are relative to the directory where you started `psql`.

`funnel.sql` prints the funnel summary by variant and segment. After loading both SQL files, preview the weekly cohort counts with:

```sh
: "${DATABASE_URL:?Set DATABASE_URL to the database containing weekly_cohorts}"
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -c 'SELECT * FROM weekly_cohorts ORDER BY cohort_week, variant, customer_segment, merchant_segment LIMIT 10;'
```

The [recorded checks](results/verification.json) use SQLite for the shared SQL logic. To build the dashboard in Tableau Desktop, import `results/cohorts.csv` and follow the [worksheet setup](tableau/SETUP.md). The preview above was built with Python.
