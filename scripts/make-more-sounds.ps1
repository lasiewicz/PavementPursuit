# Generates the qualifying announcer tones and the off-road warning buzz.
# Uses the same single-tone synth approach already proven working in the
# Invasion of the Space Pigs project (scripts/make-sounds.ps1) - a plain
# frequency-sweep tone per file, NOT the multi-note sequencer that turned
# out silent/broken last time. Each file's PCM is verified non-silent
# below before this script reports success.

$soundsDir = Join-Path $PSScriptRoot "..\source\sounds"
if (-not (Test-Path $soundsDir)) { New-Item -ItemType Directory -Path $soundsDir -Force | Out-Null }

function Write-WavTone {
    param(
        [string]$Path,
        [double]$DurationSeconds,
        [double]$StartFreq,
        [double]$EndFreq,
        [string]$Wave = "sine",
        [string]$FreqCurve = "linear",
        [string]$EnvCurve = "linear",
        [double]$NoiseMix = 0
    )

    $sampleRate = 22050
    $numSamples = [int]($DurationSeconds * $sampleRate)
    $amplitude = 0.5 * 32767
    $rand = New-Object System.Random(12345)

    $pcm = New-Object System.IO.MemoryStream
    $pcmWriter = New-Object System.IO.BinaryWriter($pcm)

    for ($i = 0; $i -lt $numSamples; $i++) {
        $t = $i / $sampleRate
        $frac = $i / $numSamples

        if ($FreqCurve -eq "exp") {
            $freq = $StartFreq * [Math]::Pow(($EndFreq / $StartFreq), $frac)
        } else {
            $freq = $StartFreq + ($EndFreq - $StartFreq) * $frac
        }
        $phase = 2 * [Math]::PI * $freq * $t

        if ($Wave -eq "square") {
            if ([Math]::Sin($phase) -ge 0) { $val = 1.0 } else { $val = -1.0 }
        } else {
            $val = [Math]::Sin($phase)
        }

        if ($NoiseMix -gt 0) {
            $noiseVal = ($rand.NextDouble() * 2) - 1
            $val = $val * (1 - $NoiseMix) + $noiseVal * $NoiseMix
        }

        if ($EnvCurve -eq "exp") {
            $envelope = [Math]::Pow(1.0 - $frac, 2)
        } else {
            $envelope = 1.0 - $frac
        }
        $sampleVal = [Int16]([Math]::Round($val * $amplitude * $envelope))
        $pcmWriter.Write($sampleVal)
    }
    $pcmWriter.Flush()
    $pcmBytes = $pcm.ToArray()

    $blockAlign = 2
    $byteRate = $sampleRate * $blockAlign
    $dataSize = $pcmBytes.Length
    $riffSize = 36 + $dataSize

    $fs = New-Object System.IO.FileStream($Path, [System.IO.FileMode]::Create)
    $writer = New-Object System.IO.BinaryWriter($fs)

    $writer.Write([System.Text.Encoding]::ASCII.GetBytes("RIFF"))
    $writer.Write([Int32]$riffSize)
    $writer.Write([System.Text.Encoding]::ASCII.GetBytes("WAVE"))
    $writer.Write([System.Text.Encoding]::ASCII.GetBytes("fmt "))
    $writer.Write([Int32]16)
    $writer.Write([Int16]1)
    $writer.Write([Int16]1)
    $writer.Write([Int32]$sampleRate)
    $writer.Write([Int32]$byteRate)
    $writer.Write([Int16]$blockAlign)
    $writer.Write([Int16]16)
    $writer.Write([System.Text.Encoding]::ASCII.GetBytes("data"))
    $writer.Write([Int32]$dataSize)
    $writer.Write($pcmBytes)

    $writer.Flush()
    $writer.Close()
    $fs.Close()
    Write-Host "Wrote $Path"
}

# two-note "prepare to qualify" arcade stinger - low beep then a higher beep
Write-WavTone -Path (Join-Path $soundsDir "qualify_tone1.wav") -DurationSeconds 0.22 -StartFreq 494 -EndFreq 494 -Wave "square" -EnvCurve "exp"
Write-WavTone -Path (Join-Path $soundsDir "qualify_tone2.wav") -DurationSeconds 0.30 -StartFreq 740 -EndFreq 740 -Wave "square" -EnvCurve "exp"

# off-road warning buzz - low buzzy rumble
Write-WavTone -Path (Join-Path $soundsDir "off_road.wav") -DurationSeconds 0.4 -StartFreq 160 -EndFreq 70 -Wave "square" -EnvCurve "exp" -NoiseMix 0.35

# ---- verify: every file must actually contain non-zero PCM samples ----
$allGood = $true
foreach ($name in @("qualify_tone1.wav", "qualify_tone2.wav", "off_road.wav")) {
    $path = Join-Path $soundsDir $name
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $dataStart = 44
    $max = 0
    for ($i = $dataStart; $i -lt $bytes.Length - 1; $i += 2) {
        $v = [BitConverter]::ToInt16($bytes, $i)
        if ([Math]::Abs($v) -gt $max) { $max = [Math]::Abs($v) }
    }
    if ($max -eq 0) {
        Write-Host "SILENT (BAD): $name"
        $allGood = $false
    } else {
        Write-Host "OK: $name - peak amplitude $max"
    }
}

if (-not $allGood) {
    throw "One or more generated sounds are silent - do not wire these in."
}
Write-Host "All sounds verified non-silent."
