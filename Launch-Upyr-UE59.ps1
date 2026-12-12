param([string]$EditorPath)
if(!$EditorPath){
 $candidates=@('F:\Unreal Engine\UE_5.9\Engine\Binaries\Win64\UnrealEditor.exe','C:\Program Files\Epic Games\UE_5.9\Engine\Binaries\Win64\UnrealEditor.exe')
 $EditorPath=$candidates|Where-Object {Test-Path -LiteralPath $_}|Select-Object -First 1
}
if(!$EditorPath -or !(Test-Path -LiteralPath $EditorPath)){
 throw 'Unreal Editor 5.9 was not found. Pass its path using -EditorPath.'
}
$project=Join-Path $PSScriptRoot 'EmberDemo\EmberDemo.uproject'
$cache=Join-Path $PSScriptRoot 'EmberDemo\Saved\LocalDDC'
New-Item -ItemType Directory -Force $cache|Out-Null
Start-Process -FilePath $EditorPath -ArgumentList @(('"'+$project+'"'),'-DDC=(Local)',('-LocalDataCachePath="'+$cache+'"'))

