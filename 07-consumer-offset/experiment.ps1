param(
    [Parameter(Mandatory)][ValidateSet('Prepare', 'Consume', 'Describe', 'Restart', 'Append')][string]$Step,
    [Parameter(Mandatory)][ValidatePattern('^[a-z0-9][a-z0-9-]{0,31}$')][string]$RunId
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../scripts/lab.ps1')
$topic = "consumer-study-7-$RunId"
$group = "study-consumer-7-$RunId"

switch ($Step) {
    Prepare {
        New-LabTopic -Topic $topic
        Send-LabRecords -Topic $topic -Records @('event-1', 'event-2', 'event-3', 'event-4', 'event-5')
    }
    Describe {
        Invoke-LabExec @('/opt/kafka/bin/kafka-consumer-groups.sh', '--bootstrap-server', 'localhost:9092',
            '--describe', '--group', $group)
    }
    Append {
        Invoke-LabExec @('/opt/kafka/bin/kafka-topics.sh', '--bootstrap-server', 'localhost:9092',
            '--describe', '--topic', $topic) | Out-Null
        Send-LabRecords -Topic $topic -Records 'event-6'
    }
    { $_ -in 'Consume', 'Restart' } {
        $arguments = @('/opt/kafka/bin/kafka-console-consumer.sh', '--bootstrap-server', 'localhost:9092',
            '--topic', $topic, '--group', $group, '--command-property', 'enable.auto.commit=true',
            '--command-property', 'auto.commit.interval.ms=1000', '--formatter-property', 'print.offset=true')
        if ($Step -eq 'Consume') {
            $arguments += '--from-beginning'
        }
        # Keep the interactive TTY so Ctrl+C can stop the consumer in the container.
        docker compose --project-directory $LabRoot -f $ComposeFile exec kafka @arguments
        if ($LASTEXITCODE -notin 0, 130) {
            throw "Console consumer exited with code $LASTEXITCODE."
        }
    }
}
