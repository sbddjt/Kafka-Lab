$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../scripts/lab.ps1')
$topic = "orders-routing-lab-$([guid]::NewGuid().ToString('N').Substring(0, 12))"
New-LabTopic -Topic $topic -Partitions 3
Invoke-LabExec @('/opt/kafka/bin/kafka-topics.sh', '--bootstrap-server', 'localhost:9092', '--describe', '--topic', $topic)

$keyed = foreach ($status in 'CREATED', 'PAID') {
    foreach ($id in 101..103) {
        'user-{0}:{{"order_id":{1},"status":"{2}"}}' -f $id, ($id + 900), $status
    }
}
Send-LabRecords -Topic $topic -Records $keyed -Keyed
$keyless = foreach ($id in 2001..2005) {
    '{"order_id":' + $id + ',"status":"CREATED"}'
}
Send-LabRecords -Topic $topic -Records $keyless
Invoke-LabExec @('/opt/kafka/bin/kafka-console-consumer.sh', '--bootstrap-server', 'localhost:9092',
    '--topic', $topic, '--from-beginning', '--max-messages', '11', '--timeout-ms', '20000',
    '--formatter-property', 'print.key=true', '--formatter-property', 'print.partition=true',
    '--formatter-property', 'print.offset=true')
