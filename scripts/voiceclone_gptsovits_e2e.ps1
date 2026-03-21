param(
    [string]$ApiBase = "http://127.0.0.1:8002/xiaozhi",
    [string]$Token = "",
    [string]$ModelId = "",
    [long]$UserId = 0,
    [string]$VoiceId = "gsv_me_01",
    [string]$RefAudioPath = "",
    [string]$GptApi = "http://127.0.0.1:9880/tts"
)

$ErrorActionPreference = "Stop"

function Assert-NotEmpty {
    param([string]$Value, [string]$Name)
    if ([string]::IsNullOrWhiteSpace($Value)) {
        throw "参数 $Name 不能为空"
    }
}

Assert-NotEmpty -Value $Token -Name "Token"
Assert-NotEmpty -Value $ModelId -Name "ModelId"
Assert-NotEmpty -Value $RefAudioPath -Name "RefAudioPath"

if (-not (Test-Path $RefAudioPath)) {
    throw "参考音频不存在: $RefAudioPath"
}

if ($UserId -le 0) {
    throw "参数 UserId 必须大于 0"
}

$headers = @{
    Authorization = "Bearer $Token"
    "Content-Type" = "application/json"
}

function Test-VoiceMatch {
    param($Item, [string]$TargetVoiceId)
    if ($null -eq $Item) { return $false }
    if ($Item.PSObject.Properties.Name -contains "voiceId") {
        if ($Item.voiceId -eq $TargetVoiceId) { return $true }
    }
    if ($Item.PSObject.Properties.Name -contains "voiceIds") {
        $v = $Item.voiceIds
        if ($v -is [System.Array]) {
            if ($v -contains $TargetVoiceId) { return $true }
        } elseif ($v -is [string]) {
            if (($v -split ",") -contains $TargetVoiceId) { return $true }
        }
    }
    return $false
}

Write-Host "[1/5] 新增音色资源..."
$createBody = @{
    modelId = $ModelId
    voiceIds = @($VoiceId)
    userId = $UserId
} | ConvertTo-Json -Depth 5

$createResp = Invoke-RestMethod -Uri "$ApiBase/voiceResource" -Method Post -Headers $headers -Body $createBody
if ($createResp.code -ne 0) {
    throw "新增音色资源失败: $($createResp.msg)"
}

Write-Host "[2/5] 查询音色资源记录..."
$listResp = Invoke-RestMethod -Uri "$ApiBase/voiceClone?page=1&limit=200&userId=$UserId&name=$VoiceId" -Method Get -Headers @{ Authorization = "Bearer $Token" }
if ($listResp.code -ne 0) {
    throw "查询音色资源失败: $($listResp.msg)"
}

$record = $null
if ($listResp.data -and $listResp.data.list) {
    $record = $listResp.data.list | Where-Object { (Test-VoiceMatch -Item $_ -TargetVoiceId $VoiceId) -and ("$($_.userId)" -eq "$UserId") } | Select-Object -First 1
}

if (-not $record) {
    throw "未找到 voiceId=$VoiceId 对应记录，请检查账号权限与资源归属"
}

$cloneId = $record.id
Write-Host "找到 cloneId: $cloneId"

Write-Host "[3/5] 上传参考音频..."
$uploadJson = & curl.exe -s -X POST "$ApiBase/voiceClone/upload" -H "Authorization: Bearer $Token" -F "id=$cloneId" -F "voiceFile=@$RefAudioPath;type=audio/wav"
try {
    $uploadResp = $uploadJson | ConvertFrom-Json
    if ($uploadResp.code -ne 0) {
        throw "上传音频失败: $($uploadResp.msg)"
    }
} catch {
    throw "上传音频失败，原始响应: $uploadJson"
}

Write-Host "[4/5] 触发复刻..."
$cloneBody = @{ cloneId = $cloneId } | ConvertTo-Json
$cloneResp = Invoke-RestMethod -Uri "$ApiBase/voiceClone/cloneAudio" -Method Post -Headers $headers -Body $cloneBody
if ($cloneResp.code -ne 0) {
    throw "触发复刻失败: $($cloneResp.msg)"
}

Start-Sleep -Seconds 1

$statusResp = Invoke-RestMethod -Uri "$ApiBase/voiceClone?page=1&limit=200&userId=$UserId&name=$VoiceId" -Method Get -Headers @{ Authorization = "Bearer $Token" }
if ($statusResp.code -ne 0) {
    throw "查询复刻状态失败: $($statusResp.msg)"
}

$statusRecord = $null
if ($statusResp.data -and $statusResp.data.list) {
    $statusRecord = $statusResp.data.list | Where-Object { $_.id -eq $cloneId } | Select-Object -First 1
}

if ($statusRecord) {
    Write-Host ("复刻状态 trainStatus={0}, trainError={1}" -f $statusRecord.trainStatus, $statusRecord.trainError)
}

Write-Host "[5/5] Direct GPT-SoVITS synthesis check..."
$ttsBody = @{
    text = "Hello, this is GPT-SoVITS integration test."
    text_lang = "zh"
    ref_audio_path = ($RefAudioPath -replace "\\", "/")
    prompt_text = "This is the reference audio transcript."
    prompt_lang = "zh"
    media_type = "wav"
} | ConvertTo-Json

$outFile = Join-Path $PSScriptRoot "..\logs\voiceclone_tts_test.wav"
try {
    Invoke-WebRequest -Uri $GptApi -Method Post -ContentType "application/json" -Body $ttsBody -OutFile $outFile
    Write-Host "Done. Test audio output: $outFile"
} catch {
    Write-Warning "Direct GPT-SoVITS check failed (does not affect clone steps 1-4). Error: $($_.Exception.Message)"
    Write-Host "Steps 1-4 completed: create resource, query record, upload reference audio, trigger clone."
}
