# New client checklist

Copy this into the client's project tracker. Typical order; adapters are the bulk of the work.

## 1. Scope (day 0)
- [ ] What is a conversion? (signup, first payment, ...) and what is its value?
- [ ] Which touchpoint sources exist? (sessions only to start; later surveys, coupons, sales touches)
- [ ] Where does spend live (Google Ads, Meta, LinkedIn, ...) and who owns the campaign / UTM list?
- [ ] Which warehouse, and who gives us access?

## 2. Raw data (day 1-2)
- [ ] Locate event data; confirm it has a durable anonymous id and, after login, a user id
- [ ] Locate users, payments and spend tables
- [ ] Set `use_demo_data: false` and declare tables in `models/adapters/_sources.yml`

## 3. Adapters (day 2-4)
- [ ] `stg_events`: bot/internal filters, referrer cleanup
- [ ] `stg_users`, `stg_payments`: revenue to the client, successful payments only
- [ ] `stg_spend` + `seeds/spend_channel_map.csv`
- [ ] `int_identity`: does anonymous -> user linking work? Check the match rate
- [ ] Set `own_domains` so internal navigation is not a referrer

## 4. Taxonomy (day 3-5)
- [ ] Get the client's real UTM conventions (usually a Google Sheet)
- [ ] Add and adjust rules in `seeds/channel_rules.csv`
- [ ] Run `assert_unclassified_share_low`; fix the top offenders it lists until under threshold

## 5. Credit and ROI (day 4-6)
- [ ] Choose window, grace and direct handling; confirm schemes with the client
- [ ] `dbt test`: credit sums to 1, spend reconciles
- [ ] Sanity check: totals by channel vs. the platform dashboards (they will disagree; note why)

## 6. Handoff
- [ ] Document what was rewritten, assumptions and known gaps
- [ ] Agree on cadence for data-quality alerts
