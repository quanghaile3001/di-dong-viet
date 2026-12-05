# Perf 1 nganh hang tren Google Ads + Meta Ads - CHI DOC, khong in token
# Mac dinh: DDV | iPhone Moi, ky hien tai = 7 ngay ket thuc hom qua (Asia/Saigon), so voi 7 ngay truoc do.
# Vi du: .\tools\perf-account.ps1 -Until 2026-12-04
#        .\tools\perf-account.ps1 -GadsId 9574075678 -FbId 735487757328909 -Name "Samsung Moi"
param(
    [string]$GadsId = '8308488196',        # DDV | iPhone Mới (Google Ads)
    [string]$FbId   = '1336618453163902',  # DDV | iPhone Mới (Meta)
    [string]$Name   = 'iPhone Moi',
    [string]$Until,                        # yyyy-MM-dd, mac dinh = hom qua (gio VN)
    [int]$Days = 7,
    [string]$JsonOut                       # tuy chon: luu toan bo so lieu ra JSON
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$inv = [Globalization.CultureInfo]::InvariantCulture

# ---------- cau hinh ----------
$cfg = @{}
Get-Content (Join-Path $PSScriptRoot '..\.env') -Encoding UTF8 | Where-Object { $_ -match '^\s*[A-Z0-9_]+=' } | ForEach-Object {
    $k, $v = $_ -split '=', 2; $cfg[$k.Trim()] = $v.Trim()
}
$vnNow = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTime]::UtcNow, 'SE Asia Standard Time')
if (-not $Until) { $Until = $vnNow.Date.AddDays(-1).ToString('yyyy-MM-dd') }
$u = [DateTime]::ParseExact($Until, 'yyyy-MM-dd', $inv)
$cur  = @{ since = $u.AddDays(-($Days - 1)).ToString('yyyy-MM-dd'); until = $Until }
$prev = @{ since = $u.AddDays(-(2 * $Days - 1)).ToString('yyyy-MM-dd'); until = $u.AddDays(-$Days).ToString('yyyy-MM-dd') }
$mtd  = @{ since = (Get-Date -Year $u.Year -Month $u.Month -Day 1).ToString('yyyy-MM-dd'); until = $Until }

function N($x) { if ($null -eq $x -or $x -eq '') { 0.0 } else { [double]::Parse([string]$x, $inv) } }
function F0($x) { ([math]::Round($x)).ToString('N0', [Globalization.CultureInfo]'vi-VN') }
function Pct($a, $b) { if ($b -eq 0) { 'n/a' } else { '{0:+0.0;-0.0}%' -f (($a - $b) / $b * 100) } }
function Ratio($a, $b) { if ($b -eq 0) { 0 } else { $a / $b } }

$out = [ordered]@{ name = $Name; read_at_vn = $vnNow.ToString('yyyy-MM-dd HH:mm:ss'); cur = $cur; prev = $prev; mtd = $mtd }

# ---------- Google Ads ----------
$tok = (Invoke-RestMethod -Method Post -Uri $cfg.GOOGLE_TOKEN_ENDPOINT -Body @{
    client_id = $cfg.GOOGLE_CLIENT_ID; client_secret = $cfg.GOOGLE_CLIENT_SECRET
    refresh_token = $cfg.GADS_REFRESH_TOKEN; grant_type = 'refresh_token' }).access_token
$gh = @{ Authorization = "Bearer $tok"; 'login-customer-id' = $cfg.GADS_LOGIN_CUSTOMER_ID }
if ($cfg.GADS_DEVELOPER_TOKEN) { $gh['developer-token'] = $cfg.GADS_DEVELOPER_TOKEN }
function Gaql($q) {
    $all = @(); $page = $null
    do {
        $b = @{ query = $q }; if ($page) { $b.pageToken = $page }
        $r = Invoke-RestMethod -Method Post -Uri "$($cfg.GADS_API_BASE)/customers/$GadsId/googleAds:search" -Headers $gh `
            -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes(($b | ConvertTo-Json)))
        if ($r.results) { $all += $r.results }; $page = $r.nextPageToken
    } while ($page)
    $all
}
function GTotals($rows) {
    $t = [ordered]@{ cost = 0.0; impr = 0.0; clicks = 0.0; conv = 0.0; value = 0.0 }
    foreach ($r in $rows) {
        $t.cost += (N $r.metrics.costMicros) / 1e6; $t.impr += N $r.metrics.impressions; $t.clicks += N $r.metrics.clicks
        $t.conv += N $r.metrics.conversions; $t.value += N $r.metrics.conversionsValue
    }
    $t
}
$gm = 'metrics.cost_micros, metrics.impressions, metrics.clicks, metrics.conversions, metrics.conversions_value'
$gDaily = Gaql "SELECT segments.date, $gm FROM customer WHERE segments.date BETWEEN '$($prev.since)' AND '$($cur.until)'"
$g = [ordered]@{
    cur  = GTotals ($gDaily | Where-Object { $_.segments.date -ge $cur.since })
    prev = GTotals ($gDaily | Where-Object { $_.segments.date -le $prev.until })
    mtd  = GTotals (Gaql "SELECT segments.date, $gm FROM customer WHERE segments.date BETWEEN '$($mtd.since)' AND '$($mtd.until)'")
}
$gCamp = Gaql "SELECT campaign.name, campaign.status, campaign.advertising_channel_type, $gm FROM campaign WHERE segments.date BETWEEN '$($cur.since)' AND '$($cur.until)' AND metrics.impressions > 0"
$gConvAct = Gaql "SELECT segments.conversion_action_name, metrics.conversions, metrics.conversions_value FROM customer WHERE segments.date BETWEEN '$($cur.since)' AND '$($cur.until)'"

# ---------- Meta ----------
$ft = $cfg.FB_ACCESS_TOKEN
$fbFields = 'spend,impressions,reach,clicks,inline_link_clicks,actions,action_values'
function FbInsights($level, $range, [switch]$Daily, [string]$extra = '') {
    $tr = [uri]::EscapeDataString((@{ since = $range.since; until = $range.until } | ConvertTo-Json -Compress))
    $url = "https://graph.facebook.com/v21.0/act_$FbId/insights?level=$level&time_range=$tr&fields=$extra$fbFields&limit=200&access_token=$ft"
    if ($Daily) { $url += '&time_increment=1' }
    $all = @()
    while ($url) { $r = Invoke-RestMethod -Uri $url; $all += $r.data; $url = $r.paging.next }
    $all
}
function Act($row, $type, $field = 'actions') {
    $s = 0.0; foreach ($a in @($row.$field)) { if ($a.action_type -eq $type) { $s += N $a.value } }; $s
}
function FTotals($rows) {
    $t = [ordered]@{ spend = 0.0; impr = 0.0; reach = 0.0; link = 0.0; lpv = 0.0; mess = 0.0; purchase = 0.0; value = 0.0 }
    foreach ($r in $rows) {
        $t.spend += N $r.spend; $t.impr += N $r.impressions; $t.reach += N $r.reach; $t.link += N $r.inline_link_clicks
        $t.lpv += Act $r 'landing_page_view'; $t.mess += Act $r 'onsite_conversion.messaging_conversation_started_7d'
        $t.purchase += Act $r 'purchase'; $t.value += Act $r 'purchase' 'action_values'
    }
    $t
}
$fDaily = FbInsights 'account' @{ since = $prev.since; until = $cur.until } -Daily
$f = [ordered]@{
    cur  = FTotals ($fDaily | Where-Object { $_.date_start -ge $cur.since })
    prev = FTotals ($fDaily | Where-Object { $_.date_start -le $prev.until })
    mtd  = FTotals (FbInsights 'account' $mtd)
}
# reach khong cong theo ngay duoc -> lay reach ky that
$f.cur.reach = N (FbInsights 'account' $cur)[0].reach
$fCamp = FbInsights 'campaign' $cur -extra 'campaign_name,objective,'

# ---------- in ket qua ----------
Write-Host "`n##### PERF DDV | $Name  (doc luc $($out.read_at_vn) gio VN)"
Write-Host "Ky nay $($cur.since)..$($cur.until)  |  ky truoc $($prev.since)..$($prev.until)  |  MTD $($mtd.since)..$($mtd.until)"

Write-Host "`n=== GOOGLE ADS ($GadsId) ==="
'{0,-14}{1,18}{2,18}{3,10}{4,18}' -f '', 'Ky nay', 'Ky truoc', 'WoW', 'MTD'
foreach ($m in @(@('Chi phi', 'cost'), @('Impressions', 'impr'), @('Clicks', 'clicks'), @('Conversions', 'conv'), @('Conv value', 'value'))) {
    '{0,-14}{1,18}{2,18}{3,10}{4,18}' -f $m[0], (F0 $g.cur[$m[1]]), (F0 $g.prev[$m[1]]), (Pct $g.cur[$m[1]] $g.prev[$m[1]]), (F0 $g.mtd[$m[1]])
}
'{0,-14}{1,18}{2,18}' -f 'CTR', ('{0:P2}' -f (Ratio $g.cur.clicks $g.cur.impr)), ('{0:P2}' -f (Ratio $g.prev.clicks $g.prev.impr))
'{0,-14}{1,18}{2,18}' -f 'CPC', (F0 (Ratio $g.cur.cost $g.cur.clicks)), (F0 (Ratio $g.prev.cost $g.prev.clicks))
'{0,-14}{1,18}{2,18}' -f 'ROAS (conv)', ('{0:N2}' -f (Ratio $g.cur.value $g.cur.cost)), ('{0:N2}' -f (Ratio $g.prev.value $g.prev.cost))
Write-Host "-- Theo ngay"
$gDaily | Sort-Object { $_.segments.date } | ForEach-Object {
    '  {0}  chi={1,12}  clicks={2,6}  conv={3,7:N1}  value={4,15}' -f $_.segments.date, (F0 ((N $_.metrics.costMicros) / 1e6)), (N $_.metrics.clicks), (N $_.metrics.conversions), (F0 (N $_.metrics.conversionsValue))
}
Write-Host "-- Campaign ky nay (theo chi)"
$gCampAgg = $gCamp | Group-Object { $_.campaign.name } | ForEach-Object {
    $t = GTotals $_.Group
    [pscustomobject]@{ name = $_.Name; type = $_.Group[0].campaign.advertisingChannelType; status = $_.Group[0].campaign.status; cost = $t.cost; clicks = $t.clicks; conv = $t.conv; value = $t.value }
} | Sort-Object cost -Descending
$gCampAgg | ForEach-Object { '  {0,12}  {1,-16} {2,-8} clicks={3,6} conv={4,7:N1} ROAS={5,6:N2}  {6}' -f (F0 $_.cost), $_.type, $_.status, $_.clicks, $_.conv, (Ratio $_.value $_.cost), $_.name }
Write-Host "-- Conversion action ky nay"
$gConvAct | Group-Object { $_.segments.conversionActionName } | ForEach-Object {
    $c = 0.0; $v = 0.0; foreach ($r in $_.Group) { $c += N $r.metrics.conversions; $v += N $r.metrics.conversionsValue }
    [pscustomobject]@{ n = $_.Name; c = $c; v = $v }
} | Sort-Object c -Descending | ForEach-Object { '  {0,9:N1} conv  {1,16}  {2}' -f $_.c, (F0 $_.v), $_.n }

Write-Host "`n=== META ADS (act_$FbId) ==="
'{0,-14}{1,18}{2,18}{3,10}{4,18}' -f '', 'Ky nay', 'Ky truoc', 'WoW', 'MTD'
foreach ($m in @(@('Chi phi', 'spend'), @('Impressions', 'impr'), @('Link clicks', 'link'), @('LPV', 'lpv'), @('Mess started', 'mess'), @('Purchase', 'purchase'), @('Purchase val', 'value'))) {
    '{0,-14}{1,18}{2,18}{3,10}{4,18}' -f $m[0], (F0 $f.cur[$m[1]]), (F0 $f.prev[$m[1]]), (Pct $f.cur[$m[1]] $f.prev[$m[1]]), (F0 $f.mtd[$m[1]])
}
'{0,-14}{1,18}' -f 'Reach (ky)', (F0 $f.cur.reach)
'{0,-14}{1,18}{2,18}' -f 'CPM', (F0 (1000 * (Ratio $f.cur.spend $f.cur.impr))), (F0 (1000 * (Ratio $f.prev.spend $f.prev.impr)))
'{0,-14}{1,18}{2,18}' -f 'CPC link', (F0 (Ratio $f.cur.spend $f.cur.link)), (F0 (Ratio $f.prev.spend $f.prev.link))
'{0,-14}{1,18}{2,18}' -f 'Cost/mess', (F0 (Ratio $f.cur.spend $f.cur.mess)), (F0 (Ratio $f.prev.spend $f.prev.mess))
Write-Host "-- Theo ngay"
$fDaily | Sort-Object date_start | ForEach-Object {
    '  {0}  chi={1,12}  link={2,6}  mess={3,5}  purchase={4,4}' -f $_.date_start, (F0 (N $_.spend)), (N $_.inline_link_clicks), (Act $_ 'onsite_conversion.messaging_conversation_started_7d'), (Act $_ 'purchase')
}
Write-Host "-- Campaign ky nay (theo chi)"
$fCamp | Sort-Object { - (N $_.spend) } | ForEach-Object {
    '  {0,12}  {1,-20} link={2,6} mess={3,5} purchase={4,4}  {5}' -f (F0 (N $_.spend)), $_.objective, (N $_.inline_link_clicks), (Act $_ 'onsite_conversion.messaging_conversation_started_7d'), (Act $_ 'purchase'), $_.campaign_name
}

if ($JsonOut) {
    $out.google = @{ totals = $g; campaigns = $gCampAgg; daily = $gDaily }
    $out.meta = @{ totals = $f; campaigns = $fCamp; daily = $fDaily }
    [IO.File]::WriteAllText($JsonOut, ($out | ConvertTo-Json -Depth 12), [Text.UTF8Encoding]::new($false))
    Write-Host "`nDa luu JSON: $JsonOut"
}
