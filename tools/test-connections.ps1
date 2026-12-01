# Kiem tra ket noi GA4 / Google Ads / Facebook Ads - CHI DOC, khong in token ra man hinh
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$envFile = Join-Path $PSScriptRoot '..\.env'
$cfg = @{}
Get-Content $envFile | Where-Object { $_ -match '^\s*[A-Z0-9_]+=' } | ForEach-Object {
    $k, $v = $_ -split '=', 2; $cfg[$k.Trim()] = $v.Trim()
}

# Chi lay tai khoan ten "DDV*", tru cac ID loai rieng duoi day
$excludeGads = @('1440740141')        # DDV | Mien Dong (CANCELED)
$excludeFb   = @('3603772613198662')  # DDV | Xe May Dien

function Get-AccessToken($refresh) {
    $r = Invoke-RestMethod -Method Post -Uri $cfg.GOOGLE_TOKEN_ENDPOINT -Body @{
        client_id = $cfg.GOOGLE_CLIENT_ID; client_secret = $cfg.GOOGLE_CLIENT_SECRET
        refresh_token = $refresh; grant_type = 'refresh_token'
    }
    return $r.access_token
}
function Show-Err($e) {
    $msg = $e.ErrorDetails.Message; if (-not $msg) { $msg = $e.Exception.Message }
    if ($msg.Length -gt 600) { $msg = $msg.Substring(0, 600) + '...' }
    Write-Host "  LOI: $msg" -ForegroundColor Red
}

# ---------- GA4 ----------
Write-Host "`n=== GA4 (property $($cfg.GA4_PROPERTY_ID)) ==="
try {
    $tok = Get-AccessToken $cfg.GA4_REFRESH_TOKEN
    Write-Host "  OAuth: OK"
    $body = @{
        dateRanges = @(@{ startDate = '7daysAgo'; endDate = 'yesterday' })
        dimensions = @(@{ name = 'date' })
        metrics    = @(@{ name = 'sessions' }, @{ name = 'totalUsers' }, @{ name = 'purchaseRevenue' })
        orderBys   = @(@{ dimension = @{ dimensionName = 'date' } })
    } | ConvertTo-Json -Depth 6
    $r = Invoke-RestMethod -Method Post -Uri "https://analyticsdata.googleapis.com/v1beta/properties/$($cfg.GA4_PROPERTY_ID):runReport" `
        -Headers @{ Authorization = "Bearer $tok" } -ContentType 'application/json' -Body $body
    $r.rows | ForEach-Object { "  {0}  sessions={1}  users={2}  revenue={3}" -f $_.dimensionValues[0].value, $_.metricValues[0].value, $_.metricValues[1].value, $_.metricValues[2].value }
} catch { Show-Err $_ }

# ---------- Google Ads ----------
Write-Host "`n=== Google Ads (MCC $($cfg.GADS_LOGIN_CUSTOMER_ID)) ==="
try {
    $tok = Get-AccessToken $cfg.GADS_REFRESH_TOKEN
    Write-Host "  OAuth: OK"
    $h = @{ Authorization = "Bearer $tok"; 'login-customer-id' = $cfg.GADS_LOGIN_CUSTOMER_ID }
    if ($cfg.GADS_DEVELOPER_TOKEN) { $h['developer-token'] = $cfg.GADS_DEVELOPER_TOKEN }
    $r = Invoke-RestMethod -Method Get -Uri "$($cfg.GADS_API_BASE)/customers:listAccessibleCustomers" -Headers $h
    Write-Host "  Accessible customers: $($r.resourceNames -join ', ')"
    $q = @{ query = "SELECT customer_client.id, customer_client.descriptive_name, customer_client.manager, customer_client.status FROM customer_client WHERE customer_client.level <= 1" } | ConvertTo-Json
    $r2 = Invoke-RestMethod -Method Post -Uri "$($cfg.GADS_API_BASE)/customers/$($cfg.GADS_LOGIN_CUSTOMER_ID)/googleAds:search" -Headers $h -ContentType 'application/json' -Body $q
    $r2.results | Where-Object { $_.customerClient.descriptiveName -like 'DDV*' -and $_.customerClient.id -notin $excludeGads } | ForEach-Object { "  {0}  {1}  manager={2}  {3}" -f $_.customerClient.id, $_.customerClient.descriptiveName, $_.customerClient.manager, $_.customerClient.status }
} catch { Show-Err $_ }

# ---------- Facebook Ads ----------
Write-Host "`n=== Facebook Ads (business $($cfg.FB_BUSINESS_ID)) ==="
try {
    $t = $cfg.FB_ACCESS_TOKEN
    $me = Invoke-RestMethod -Uri "https://graph.facebook.com/v21.0/me?fields=id,name&access_token=$t"
    Write-Host "  Token cua: $($me.name) ($($me.id))"
    $acc = Invoke-RestMethod -Uri "https://graph.facebook.com/v21.0/$($cfg.FB_BUSINESS_ID)/owned_ad_accounts?fields=account_id,name,account_status,currency&limit=50&access_token=$t"
    $ddv = @($acc.data | Where-Object { $_.name -like 'DDV*' -and $_.account_id -notin $excludeFb })
    Write-Host "  DDV ad accounts: $($ddv.Count)"
    $ddv | ForEach-Object { "  act_{0}  {1}  status={2}  {3}" -f $_.account_id, $_.name, $_.account_status, $_.currency }
} catch { Show-Err $_ }
