#!/usr/bin/env python3
"""Kiem tra ket noi GA4 / Google Ads / Facebook Ads - CHI DOC, khong in token.
Ban Python tuong duong tools/test-connections.ps1 (dung tren macOS/Linux).
Chay: python3 tools/test_connections.py
"""
import json
import pathlib
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
cfg = {}
for line in (ROOT / ".env").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line and not line.startswith("#") and "=" in line:
        k, v = line.split("=", 1)
        cfg[k.strip()] = v.strip()

# Chi lay tai khoan ten "DDV*", tru cac ID loai rieng duoi day
EXCLUDE_GADS = {"1440740141"}        # DDV | Mien Dong (CANCELED)
EXCLUDE_FB = {"3603772613198662"}    # DDV | Xe May Dien
FB_VER = "v21.0"


def http(method, url, headers=None, data=None, form=None):
    body = None
    headers = dict(headers or {})
    if form is not None:
        body = urllib.parse.urlencode(form).encode()
        headers["Content-Type"] = "application/x-www-form-urlencoded"
    elif data is not None:
        body = json.dumps(data).encode()
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read().decode())
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"HTTP {e.code}: {e.read().decode()[:600]}") from None


def access_token(refresh):
    r = http("POST", cfg["GOOGLE_TOKEN_ENDPOINT"], form={
        "client_id": cfg["GOOGLE_CLIENT_ID"],
        "client_secret": cfg["GOOGLE_CLIENT_SECRET"],
        "refresh_token": refresh,
        "grant_type": "refresh_token",
    })
    return r["access_token"]


def section(title, fn):
    print(f"\n=== {title} ===")
    try:
        fn()
    except Exception as e:  # noqa: BLE001
        print(f"  LOI: {e}")


def ga4():
    tok = access_token(cfg["GA4_REFRESH_TOKEN"])
    print("  OAuth: OK")
    r = http("POST",
             f"https://analyticsdata.googleapis.com/v1beta/properties/{cfg['GA4_PROPERTY_ID']}:runReport",
             headers={"Authorization": f"Bearer {tok}"},
             data={
                 "dateRanges": [{"startDate": "7daysAgo", "endDate": "yesterday"}],
                 "dimensions": [{"name": "date"}],
                 "metrics": [{"name": "sessions"}, {"name": "totalUsers"}, {"name": "purchaseRevenue"}],
                 "orderBys": [{"dimension": {"dimensionName": "date"}}],
             })
    for row in r.get("rows", []):
        d = row["dimensionValues"][0]["value"]
        m = [x["value"] for x in row["metricValues"]]
        print(f"  {d}  sessions={m[0]}  users={m[1]}  revenue={m[2]}")


def gads():
    tok = access_token(cfg["GADS_REFRESH_TOKEN"])
    print("  OAuth: OK")
    h = {"Authorization": f"Bearer {tok}", "login-customer-id": cfg["GADS_LOGIN_CUSTOMER_ID"]}
    if cfg.get("GADS_DEVELOPER_TOKEN"):
        h["developer-token"] = cfg["GADS_DEVELOPER_TOKEN"]
    base = cfg["GADS_API_BASE"]
    r = http("GET", f"{base}/customers:listAccessibleCustomers", headers=h)
    print(f"  Accessible customers: {', '.join(r.get('resourceNames', []))}")
    q = ("SELECT customer_client.id, customer_client.descriptive_name, customer_client.manager, "
         "customer_client.status FROM customer_client WHERE customer_client.level <= 1")
    r2 = http("POST", f"{base}/customers/{cfg['GADS_LOGIN_CUSTOMER_ID']}/googleAds:search",
              headers=h, data={"query": q})
    for x in r2.get("results", []):
        c = x["customerClient"]
        if c.get("descriptiveName", "").startswith("DDV") and str(c["id"]) not in EXCLUDE_GADS:
            print(f"  {c['id']}  {c['descriptiveName']}  manager={c.get('manager')}  {c.get('status')}")


def fb():
    t = cfg["FB_ACCESS_TOKEN"]
    me = http("GET", f"https://graph.facebook.com/{FB_VER}/me?fields=id,name&access_token={t}")
    print(f"  Token cua: {me.get('name')} ({me.get('id')})")
    acc = http("GET", f"https://graph.facebook.com/{FB_VER}/{cfg['FB_BUSINESS_ID']}/owned_ad_accounts"
                      f"?fields=account_id,name,account_status,currency&limit=100&access_token={t}")
    ddv = [a for a in acc.get("data", [])
           if a.get("name", "").startswith("DDV") and a["account_id"] not in EXCLUDE_FB]
    print(f"  DDV ad accounts: {len(ddv)}")
    for a in ddv:
        print(f"  act_{a['account_id']}  {a['name']}  status={a['account_status']}  {a['currency']}")


section(f"GA4 (property {cfg['GA4_PROPERTY_ID']})", ga4)
section(f"Google Ads (MCC {cfg['GADS_LOGIN_CUSTOMER_ID']})", gads)
section(f"Facebook Ads (business {cfg['FB_BUSINESS_ID']})", fb)
