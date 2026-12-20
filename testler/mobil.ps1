param([string]$Motor="godot")
$ErrorActionPreference="Stop"
$proje=Split-Path $PSScriptRoot -Parent
$hata=0
foreach($evren in @(64,16)){
foreach($d in @(
  @("2868x1320","180,0,2508,1257","mavi"),
  @("2400x1080","80,0,2240,1032","kizil"),
  @("1278x720","0,0,1278,720","mor"),
  @("1024x768","0,0,1024,768","oncu07"),
  @("1600x720","128,0,1472,720","kamuflaj")
)){
  $ek=@()
  if($d[2] -eq "mavi"){ $ek=@("--kredi-denet") }
  $log=& $Motor --headless --fixed-fps 60 --path $proje --quit-after 480 res://testler/mobil.tscn -- --evren $evren --bolum 1 --god --sessiz --dokunmatik-test --pencere $d[0] --guvenli-alan $d[1] --karakter $d[2] @ek 2>&1
  $son=$LASTEXITCODE
  Write-Output $d[2]
  $log | ForEach-Object { $_.ToString() }
  if($son -ne 0 -or !($log -match "MOBIL .+ hata=0") -or ($log -match "SCRIPT ERROR|^ERROR:")){ $hata++ }
}
}
if($hata){throw "$hata deneme başarısız."}
