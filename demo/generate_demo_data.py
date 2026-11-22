"""Generate a synthetic freemium-SaaS dataset (sessions only) for the attribution demo.

Writes demo/seeds/raw_events.csv, raw_users.csv, raw_payments.csv, raw_spend.csv.
Deterministic: same seed -> same files. Run: python demo/generate_demo_data.py

The data has deliberate properties so the outputs are interesting:
  * paid social (meta) has high spend and weak conversion; paid search converts well
  * review sites and AI referrals are small but efficient
  * a few messy utm values exist so the unclassified-share check has something to find
  * some paid-search sessions only carry gclid (no utms)
  * some visitors come back on a second device (no identity link on pre-signup sessions)
"""
import csv, math, random
from datetime import datetime, timedelta
from pathlib import Path

random.seed(515519)
OUT = Path(__file__).parent / "seeds"
OUT.mkdir(parents=True, exist_ok=True)

START = datetime(2026, 5, 1)
DAYS = 180
SITE = "https://acmepay.example"
N_VISITORS = 12000

# channel -> (traffic weight, signup rate per visitor-session, paid rate among signups, entry builder key)
CHANNELS = {
    "direct":         (0.18, 0.030, 0.30),
    "organic_search": (0.20, 0.035, 0.25),
    "paid_search":    (0.15, 0.060, 0.30),
    "paid_social":    (0.17, 0.012, 0.12),
    "organic_social": (0.07, 0.015, 0.15),
    "email":          (0.06, 0.050, 0.28),
    "referral":       (0.05, 0.030, 0.22),
    "review_sites":   (0.03, 0.090, 0.35),
    "organic_ai":     (0.04, 0.070, 0.33),
    "community":      (0.03, 0.040, 0.20),
    "messy":          (0.02, 0.020, 0.20),
}
NAMES = list(CHANNELS)
WEIGHTS = [CHANNELS[n][0] for n in NAMES]

PAID_SEARCH_CAMPAIGNS = ["brand_search", "nonbrand_payments", "nonbrand_checkout"]
PAID_SOCIAL = [("meta", "retarget_meta"), ("meta", "lookalike_meta"), ("linkedin", "li_founders"), ("reddit", "reddit_devs")]
PAGES = ["/", "/pricing", "/features", "/docs", "/blog/payment-fees", "/signup"]
SEARCH = ["https://www.google.com/", "https://www.bing.com/", "https://duckduckgo.com/"]
AI = ["https://chatgpt.com/", "https://www.perplexity.ai/", "https://claude.ai/"]
REVIEW = ["https://www.g2.com/products/acmepay", "https://www.capterra.com/p/acmepay"]
SOCIAL = ["https://www.linkedin.com/", "https://t.co/abc", "https://www.youtube.com/"]
COMM = ["https://news.ycombinator.com/", "https://www.reddit.com/r/startups/"]
REFERRALS = ["https://some-blog.example/post", "https://partner-site.example/tools", "https://newsletter.example/issue-12"]


def entry(channel):
    """Return (landing_path_with_query, referrer_url) for a channel."""
    page = random.choice(PAGES[:5])
    if channel == "direct":
        return page, ""
    if channel == "organic_search":
        return page, random.choice(SEARCH)
    if channel == "paid_search":
        camp = random.choice(PAID_SEARCH_CAMPAIGNS)
        src = random.choices(["google", "Google", "bing"], [6, 1, 2])[0]
        if random.random() < 0.15:  # auto-tagged only
            return f"{page}?gclid=Cj{random.randint(10**6, 10**7)}", random.choice(SEARCH[:1])
        med = random.choice(["cpc", "cpc", "CPC", "ppc"])
        return f"{page}?utm_source={src}&utm_medium={med}&utm_campaign={camp}&utm_term=online+payments", random.choice(SEARCH)
    if channel == "paid_social":
        plat, camp = random.choice(PAID_SOCIAL)
        src = {"meta": random.choice(["facebook", "instagram"]), "linkedin": "linkedin", "reddit": "reddit"}[plat]
        return f"{page}?utm_source={src}&utm_medium=paid_social&utm_campaign={camp}", {"meta": "https://l.facebook.com/", "linkedin": "https://www.linkedin.com/", "reddit": "https://www.reddit.com/"}[plat]
    if channel == "organic_social":
        return page, random.choice(SOCIAL)
    if channel == "email":
        return f"{page}?utm_source=newsletter&utm_medium=email&utm_campaign=monthly_update", ""
    if channel == "referral":
        return page, random.choice(REFERRALS)
    if channel == "review_sites":
        return page, random.choice(REVIEW)
    if channel == "organic_ai":
        return page, random.choice(AI)
    if channel == "community":
        return page, random.choice(COMM)
    if channel == "messy":
        return f"{page}?utm_source=misc&utm_medium=promo&utm_campaign=spring_push", ""
    raise ValueError(channel)


def day_weight(channel, d):
    """Mild seasonality plus a paid-search ramp mid-period."""
    w = 1 + 0.2 * math.sin(d / 14.0)
    if channel == "paid_search" and d > 90:
        w *= 1.4
    if channel == "paid_social" and d > 120:
        w *= 0.7
    return w


events, users, payments = [], [], []
eid = 0
uid = 0


def add_session(anon, user_id, ts, channel):
    global eid
    path, ref = entry(channel)
    n_pages = random.choices([1, 2, 3, 4, 5], [40, 25, 18, 10, 7])[0]
    t = ts
    for i in range(n_pages):
        eid += 1
        url = SITE + (path if i == 0 else random.choice(PAGES))
        events.append([f"e{eid:07d}", anon, user_id or "", t.strftime("%Y-%m-%d %H:%M:%S"),
                       url, ref if i == 0 else SITE + "/"])
        t += timedelta(seconds=random.randint(15, 240))
    return t


for v in range(N_VISITORS):
    anon = f"a{v:06d}"
    n_sessions = random.choices([1, 2, 3, 4], [55, 25, 14, 6])[0]
    start_day = random.randint(0, DAYS - 1)
    day = start_day
    user_id = None
    signed_up = False
    for s in range(n_sessions):
        if s == 0:
            ch = random.choices(NAMES, [w * day_weight(n, day) for n, w in zip(NAMES, WEIGHTS)])[0]
        else:
            # return visits skew direct / organic / email
            ch = random.choices(["direct", "organic_search", "email", ch], [40, 20, 15, 25])[0]
        ts = START + timedelta(days=day, seconds=random.randint(8 * 3600, 22 * 3600))
        end = add_session(anon, user_id, ts, ch)
        if not signed_up and random.random() < CHANNELS[ch][1] * (1.6 if s > 0 else 1.0):
            uid += 1
            user_id = f"u{uid:06d}"
            signed_up = True
            signup_at = end + timedelta(seconds=random.randint(20, 120))
            users.append([user_id, signup_at.strftime("%Y-%m-%d %H:%M:%S")])
            eid += 1
            events.append([f"e{eid:07d}", anon, user_id, signup_at.strftime("%Y-%m-%d %H:%M:%S"),
                           SITE + "/signup/complete", SITE + "/signup"])
            # payment behaviour
            if random.random() < CHANNELS[ch][2]:
                first = signup_at + timedelta(days=random.expovariate(1 / 6.0), seconds=random.randint(0, 80000))
                n_pay = 1 + int(random.expovariate(1 / 8.0))
                scale = random.lognormvariate(1.0, 0.8)
                t = first
                for k in range(n_pay):
                    if t < START + timedelta(days=DAYS + 20):
                        payments.append([f"p{len(payments)+1:07d}", user_id, t.strftime("%Y-%m-%d %H:%M:%S"),
                                         f"{max(0.5, random.lognormvariate(1.2, 0.7) * scale * 4):.2f}",
                                         random.choices(["succeeded", "failed"], [96, 4])[0]])
                    t += timedelta(days=random.expovariate(1 / 3.0), seconds=random.randint(0, 40000))
        day += random.randint(1, 14)
        if day >= DAYS + 20:
            break

# spend (daily by platform x campaign)
spend = []
for d in range(DAYS):
    date = (START + timedelta(days=d)).date().isoformat()
    ramp = 1.4 if d > 90 else 1.0
    for camp, base in zip(PAID_SEARCH_CAMPAIGNS, [30, 55, 45]):
        for plat in ["google_ads"] + (["bing_ads"] if camp != "brand_search" else []):
            amt = 0.25 * base * ramp * (1 if plat == "google_ads" else 0.35) * random.uniform(0.8, 1.2)
            clicks = int(amt / random.uniform(1.6, 3.2))
            spend.append([date, plat, camp, f"{amt:.2f}", clicks * random.randint(12, 25), clicks])
    for plat, camp, base in [("meta_ads", "retarget_meta", 60), ("meta_ads", "lookalike_meta", 110),
                              ("linkedin_ads", "li_founders", 80), ("reddit_ads", "reddit_devs", 25)]:
        amt = 0.25 * base * (0.7 if d > 120 else 1.0) * random.uniform(0.8, 1.2)
        clicks = int(amt / random.uniform(1.0, 4.0))
        spend.append([date, plat, camp, f"{amt:.2f}", clicks * random.randint(30, 60), clicks])


def write(name, header, rows):
    with open(OUT / name, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
    print(f"{name}: {len(rows):,} rows")


events.sort(key=lambda r: r[3])
write("raw_events.csv", ["event_id", "anonymous_id", "user_id", "event_at", "page_url", "referrer_url"], events)
write("raw_users.csv", ["user_id", "signup_at"], users)
write("raw_payments.csv", ["payment_id", "user_id", "paid_at", "amount", "status"], payments)
write("raw_spend.csv", ["spend_date", "platform", "campaign", "spend", "impressions", "clicks"], spend)
