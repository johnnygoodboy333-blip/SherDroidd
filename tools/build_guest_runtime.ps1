# Copyright 2026 Elixir Project Authors
# Licensed under the Apache License, Version 2.0
param(
  [string]$BuildDir = '',
  [string]$Platform = 'android-31'
)
. "$PSScriptRoot\sherdroidd_env.ps1"
if (-not $BuildDir) { $BuildDir = Join-Path $SherDroiddEnv.BuildRoot 'guest-runtime' }

$source = Join-Path $PSScriptRoot '..\guest'
& $SherDroiddEnv.CMake -S $source -B $BuildDir -G Ninja `
  "-DCMAKE_MAKE_PROGRAM=$($SherDroiddEnv.Ninja)" `
  "-DCMAKE_TOOLCHAIN_FILE=$($SherDroiddEnv.NdkToolchain)" `
  -DANDROID_ABI=x86_64 "-DANDROID_PLATFORM=$Platform" `
  -DCMAKE_BUILD_TYPE=Release
if ($LASTEXITCODE -ne 0) { throw 'guest runtime configure failed' }
& $SherDroiddEnv.CMake --build $BuildDir
if ($LASTEXITCODE -ne 0) { throw 'guest runtime build failed' }
Get-ChildItem $BuildDir -Filter *.so | Select-Object Name, Length
