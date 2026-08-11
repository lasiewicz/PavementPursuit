# Generates a synthesized "prepare to qualify" style arcade racing fanfare -
# a short triumphant chiptune jingle in the spirit of early-80s racing
# cabinets (Pole Position, etc): a punchy square-wave arpeggio that climbs to
# a held, harmonized final note. Original composition, not a transcription of
# any specific game's copyrighted melody - same genre feel, different tune.
#
# Not part of any build pipeline yet - run manually:
#   powershell -File scripts\make-qualify-fanfare.ps1

$soundsDir = Join-Path $PSScriptRoot "..\sounds"
if (-not (Test-Path $soundsDir)) { New-Item -ItemType Directory -Path $soundsDir -Force | Out-Null }

$sampleRate = 22050
$amplitude = 0.5 * 32767

# equal-temperament note table (A4 = 440Hz)
$NOTES = @{
    "C4" = 261.63; "D4" = 293.66; "E4" = 329.63; "F4" = 349.23
    "G4" = 392.00; "A4" = 440.00; "B4" = 493.88
    "C5" = 523.25; "D5" = 587.33; "E5" = 659.25; "F5" = 698.46
    "G5" = 783.99; "A5" = 880.00; "B5" = 987.77
    "C6" = 1046.50
}

function Get-ToneSamples {
    param(
        [double]$Freq,
        [double]$Duration,
        [double]$HarmonyFreq = 0,
        [double]$HarmonyMix = 0.4,
        [double]$VibratoRate = 0,
        [double]$VibratoDepth = 0
    )

    $numSamples = [int]($Duration * $sampleRate)
    $samples = New-Object 'double[]' $numSamples

    if ($Freq -le 0) {
        return $samples  # rest - silence
    }

    $attackSamples = [Math]::Min([int](0.006 * $sampleRate), [int]($numSamples * 0.15))
    $releaseSamples = [Math]::Min([int](0.03 * $sampleRate), [int]($numSamples * 0.25))

    for ($i = 0; $i -lt $numSamples; $i++) {
        $t = $i / $sampleRate

        $f = $Freq
        if ($VibratoRate -gt 0) {
            $f = $f + [Math]::Sin(2 * [Math]::PI * $VibratoRate * $t) * $VibratoDepth
        }

        $phase = 2 * [Math]::PI * $f * $t
        $val = if ([Math]::Sin($phase) -ge 0) { 1.0 } else { -1.0 }

        if ($HarmonyFreq -gt 0) {
            $hPhase = 2 * [Math]::PI * $HarmonyFreq * $t
            $hVal = if ([Math]::Sin($hPhase) -ge 0) { 1.0 } else { -1.0 }
            $val = ($val * (1 - $HarmonyMix)) + ($hVal * $HarmonyMix)
        }

        # simple attack/sustain/release envelope so notes don't click
        if ($i -lt $attackSamples) {
            $env = $i / [Math]::Max(1, $attackSamples)
        } elseif ($i -ge ($numSamples - $releaseSamples)) {
            $env = ($numSamples - $i) / [Math]::Max(1, $releaseSamples)
        } else {
            $env = 1.0
        }

        $samples[$i] = $val * $env
    }

    return $samples
}

function Write-WavMelody {
    param(
        [string]$Path,
        [array]$Notes  # each: @{ Note="C5"; Dur=0.09; Gap=0.012; Harmony=""; VibratoRate=0; VibratoDepth=0 }
    )

    $allSamples = New-Object System.Collections.Generic.List[double]

    foreach ($n in $Notes) {
        $freq = if ($n.Note -and $n.Note -ne "") { $NOTES[$n.Note] } else { 0 }
        $harmonyFreq = if ($n.Harmony -and $n.Harmony -ne "") { $NOTES[$n.Harmony] } else { 0 }
        $vibRate = if ($n.VibratoRate) { $n.VibratoRate } else { 0 }
        $vibDepth = if ($n.VibratoDepth) { $n.VibratoDepth } else { 0 }

        $toneSamples = Get-ToneSamples -Freq $freq -Duration $n.Dur -HarmonyFreq $harmonyFreq -VibratoRate $vibRate -VibratoDepth $vibDepth
        foreach ($s in $toneSamples) { $allSamples.Add($s) }

        $gap = if ($n.Gap) { $n.Gap } else { 0 }
        if ($gap -gt 0) {
            $gapSamples = [int]($gap * $sampleRate)
            for ($j = 0; $j -lt $gapSamples; $j++) { $allSamples.Add(0.0) }
        }
    }

    $pcm = New-Object System.IO.MemoryStream
    $pcmWriter = New-Object System.IO.BinaryWriter($pcm)
    foreach ($s in $allSamples) {
        $sampleVal = [Int16]([Math]::Round($s * $amplitude))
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
    Write-Host "Wrote $Path ($($allSamples.Count) samples, $([Math]::Round($allSamples.Count / $sampleRate, 2))s)"
}

# Rising arpeggio, echo back down, second rising run, held harmonized finish -
# classic "get ready to race" fanfare shape at a brisk ~165bpm feel.
$fanfare = @(
    @{ Note = "C5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "E5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "G5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "C6"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "G5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "E5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "C5"; Dur = 0.16;  Gap = 0.05 }

    @{ Note = "G4"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "C5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "E5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "G5"; Dur = 0.085; Gap = 0.01 }
    @{ Note = "C6"; Dur = 0.6; Harmony = "G5"; VibratoRate = 6; VibratoDepth = 4 }
)

Write-WavMelody -Path (Join-Path $soundsDir "qualify_fanfare.wav") -Notes $fanfare
