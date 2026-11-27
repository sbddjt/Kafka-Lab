$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../scripts/lab.ps1')
$suffix = [guid]::NewGuid().ToString('N').Substring(0, 12)
$runDirectory = Join-Path $PSScriptRoot "runs/$suffix"
New-Item -ItemType Directory -Path $runDirectory -Force | Out-Null

$summary = foreach ($linger in 0, 50) {
    $topic = "producer-linger-$linger-$suffix"
    New-LabTopic -Topic $topic | Out-Host
    Invoke-LabExec @('/opt/kafka/bin/kafka-producer-perf-test.sh', '--bootstrap-server', 'localhost:9092',
        '--topic', $topic, '--num-records', '3000', '--record-size', '100', '--throughput', '300',
        '--command-property', 'acks=all', 'batch.size=16384', "linger.ms=$linger") |
        Tee-Object -FilePath (Join-Path $runDirectory "linger-$linger.txt") | Out-Host

    $path = "/var/lib/kafka/data/$topic-0"
    $logs = @(Invoke-LabExec @('ls', '-1', $path) | Where-Object { $_ -match '^\d{20}\.log$' })
    $batches = foreach ($log in $logs) {
        Invoke-LabExec @('/opt/kafka/bin/kafka-dump-log.sh', '--files', "$path/$log", '--deep-iteration') |
            ForEach-Object {
                if ($_ -match '^baseOffset:\s+(\d+).*?\bcount:\s+(\d+).*?\bsize:\s+(\d+)') {
                    [pscustomobject]@{
                        BaseOffset = [long]$Matches[1]
                        Records = [int]$Matches[2]
                        Bytes = [int]$Matches[3]
                    }
                }
            }
    }
    $records = $batches | Measure-Object -Property Records -Sum -Average -Maximum
    $bytes = $batches | Measure-Object -Property Bytes -Average -Maximum
    if ($records.Sum -ne 3000) {
        throw "Expected 3000 records in $topic, found $($records.Sum)."
    }
    $batches | Export-Csv -NoTypeInformation -Encoding UTF8 -Path (Join-Path $runDirectory "batches-$linger.csv")
    [pscustomobject]@{
        LingerMs = $linger
        Records = $records.Sum
        Batches = $records.Count
        MeanRecordsPerBatch = [math]::Round($records.Average, 2)
        MaxRecordsPerBatch = $records.Maximum
        MeanBatchBytes = [math]::Round($bytes.Average, 2)
        MaxBatchBytes = $bytes.Maximum
    }
}
$summary | Export-Csv -NoTypeInformation -Encoding UTF8 -Path (Join-Path $runDirectory 'summary.csv')
$summary | Format-Table -AutoSize
Write-Host $runDirectory
