param([ValidateRange(1, 10000)][int]$IndexThroughput = 300)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../scripts/lab.ps1')
$suffix = [guid]::NewGuid().ToString('N').Substring(0, 12)
$topic = "storage-log-lab-$suffix"
$dump = '/opt/kafka/bin/kafka-dump-log.sh'
$base = '00000000000000000000'

New-LabTopic -Topic $topic -Configs 'segment.ms=10000'
Send-LabRecords -Topic $topic -Records 'first-message'
Start-Sleep -Seconds 11
Send-LabRecords -Topic $topic -Records 'second-message'
$path = "/var/lib/kafka/data/$topic-0"
Invoke-LabExec @('ls', '-lah', $path)
Invoke-LabExec @($dump, '--files', "$path/$base.log", '--print-data-log')

foreach ($interval in 256, 8192) {
    $topic = "idx-$interval-lab-$suffix"
    New-LabTopic -Topic $topic -Configs @("index.interval.bytes=$interval", 'segment.bytes=1048576')
    Invoke-LabExec @('/opt/kafka/bin/kafka-producer-perf-test.sh', '--bootstrap-server', 'localhost:9092',
        '--topic', $topic, '--num-records', '6000', '--record-size', '512', '--throughput', "$IndexThroughput",
        '--command-property', 'linger.ms=0', 'acks=all', 'compression.type=none')
    $path = "/var/lib/kafka/data/$topic-0"
    $logs = @(Invoke-LabExec @('ls', '-1', $path) | Where-Object { $_ -match '^\d{20}\.log$' })
    if ($logs.Count -lt 2) {
        throw "The first segment is still active: $topic"
    }
    Invoke-LabExec @('ls', '-l', "$path/$base.log", "$path/$base.index", "$path/$base.timeindex")
    Invoke-LabExec @($dump, '--files', "$path/$base.index,$path/$base.timeindex") | Select-Object -First 24
}
