# attribution

A jumpstart for marketing attribution on a customer's warehouse (dbt + BigQuery).

Per client, you rewrite the **adapters** (a few small SQL files that map their raw data to
four standard tables). Everything downstream (taxonomy, credit, ROI, data-quality tests)
is reused unchanged.

```
raw events / users / payments / spend
        |  adapters (edit per client)         models/adapters/
        v
touchpoints  customers  conversions  ad_spend  <- the contract    models/core/_contracts.yml
        |
        v   seeds/channel_rules.csv (taxonomy)     macros/credit_weight.sql (schemes)
attribution_credit   (conversion x touchpoint x scheme, weights sum to 1)
        |
        v
roi_by_channel   (credit + spend; filter to ONE scheme before summing spend)
```

Credit is *assigned*, not causal. See `docs/` for how to read it next to other views.

## Run the demo

```
python3 -m venv .venv && source .venv/bin/activate
pip install dbt-bigquery
cp profiles.example.yml profiles.yml        # set project, dataset, keyfile (gitignored)
export DBT_PROFILES_DIR=$PWD
dbt deps && dbt debug
python demo/generate_demo_data.py           # optional: regenerate the synthetic data
dbt seed && dbt run && dbt test
```

Demo data: a synthetic freemium SaaS with payment-processing revenue, sessions only
(`demo/seeds/raw_*.csv`). Paid search is efficient, paid social is not, and a few messy utm
values exist so the data-quality checks have something to find.

## Layout

| Path | What |
|---|---|
| `models/adapters/` | Per-client SQL: raw -> standard columns, sessionization, identity, spend mapping |
| `models/core/` | The contract tables and `attribution_credit` |
| `models/reporting/` | `roi_by_channel` |
| `seeds/channel_rules.csv` | Taxonomy: regex rules by priority (utm source/medium, campaign, referrer host) |
| `seeds/spend_channel_map.csv` | Ad platform -> channel/subchannel so spend joins to credit |
| `macros/` | Credit weights, url parsing, `raw()` switch between demo and real sources |
| `tests/` | Credit sums to 1, spend reconciles, unclassified and unattributed shares |
| `docs/onboarding.md` | Checklist for a new client |

## Settings (dbt_project.yml vars)

Attribution window, session timeout, conversion grace, direct-visit handling, LTV window,
schemes and data-quality thresholds are all vars; override per client.
