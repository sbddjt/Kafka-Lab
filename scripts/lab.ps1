$LabRoot = Split-Path -Parent $PSScriptRoot
$ComposeFile = Join-Path $LabRoot 'docker-compose.yml'

function Invoke-LabExec {
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [string[]]$InputLines
    )
    if ($PSBoundParameters.ContainsKey('InputLines')) {
        $InputLines | docker compose --project-directory $LabRoot -f $ComposeFile exec -T kafka @Arguments
    } else {
        docker compose --project-directory $LabRoot -f $ComposeFile exec -T kafka @Arguments
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Docker Compose exec failed ($LASTEXITCODE): $($Arguments[0])"
    }
}

function New-LabTopic {
    param([string]$Topic, [int]$Partitions = 1, [string[]]$Configs = @())
    $arguments = @('/opt/kafka/bin/kafka-topics.sh', '--bootstrap-server', 'localhost:9092',
        '--create', '--topic', $Topic, '--partitions', "$Partitions", '--replication-factor', '1')
    foreach ($config in $Configs) {
        $arguments += @('--config', $config)
    }
    Invoke-LabExec -Arguments $arguments
}

function Send-LabRecords {
    param([string]$Topic, [string[]]$Records, [switch]$Keyed)
    $arguments = @('/opt/kafka/bin/kafka-console-producer.sh', '--bootstrap-server', 'localhost:9092', '--topic', $Topic)
    if ($Keyed) {
        $arguments += @('--reader-property', 'parse.key=true', '--reader-property', 'key.separator=:')
    }
    Invoke-LabExec -Arguments $arguments -InputLines $Records
}
