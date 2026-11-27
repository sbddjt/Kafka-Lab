# 7편 · Consumer Offset

## 1. 실험 목적

Consumer가 데이터를 가져오는 Pull 모델과, 그룹 재시작 때 커밋한 Offset으로 소비를 이어가는 것을 확인한다.

## 2. 실험 환경

Windows PowerShell, Docker Desktop의 Linux 컨테이너, Apache Kafka 4.3.1, KRaft 단일 Broker. 컨테이너 안의 Kafka CLI는 `localhost:9092`로 접속한다. Partition과 복제 계수 각 1, 초기 이벤트 5건, Auto Commit 1,000ms.

## 3. 가설

처음 다섯 건을 읽고 다음 위치인 Offset 5가 커밋되면, 같은 Group을 재시작할 때 기존 다섯 건을 건너뛰고 새 레코드를 읽는다.

## 4. 실험 방법 및 실행 명령어

### 원문 실험

같은 Topic이나 Group을 쓴 적이 있으면 모든 관련 명령에서 새 이름을 사용한다. Producer에 아래 이벤트를 입력하고 Ctrl+C로 종료한다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --create --topic consumer-study-7 --partitions 1 --replication-factor 1
docker compose exec kafka /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic consumer-study-7
```
```text
event-1
event-2
event-3
event-4
event-5
```
```powershell
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic consumer-study-7 --group study-consumer-7 --from-beginning --consumer-property enable.auto.commit=true --consumer-property auto.commit.interval.ms=1000
```

다섯 줄이 출력된 뒤 몇 초 기다려 Auto Commit을 허용한다. Ctrl+C로 종료한 후 그룹을 조회한다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-consumer-groups.sh --bootstrap-server localhost:9092 --describe --group study-consumer-7
```

같은 Group을 재시작한다. 다른 터미널에서 Producer를 열고 새 이벤트를 한 건 전송한다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic consumer-study-7 --group study-consumer-7 --consumer-property enable.auto.commit=true --consumer-property auto.commit.interval.ms=1000
```

### 재현 스크립트

```powershell
$run = [guid]::NewGuid().ToString('N').Substring(0, 12)
.\07-consumer-offset\experiment.ps1 -Step Prepare -RunId $run
.\07-consumer-offset\experiment.ps1 -Step Consume -RunId $run
# 다섯 줄을 읽고 몇 초 뒤 Ctrl+C. 그 다음 진행한다.
.\07-consumer-offset\experiment.ps1 -Step Describe -RunId $run
$run  # 두 번째 터미널에 전달할 ID
.\07-consumer-offset\experiment.ps1 -Step Restart -RunId $run
```

두 번째 터미널의 저장소 루트에서 `$run`에 같은 ID를 대입한다. 재시작 Consumer가 그룹에 연결된 뒤 실행한다.

```powershell
.\07-consumer-offset\experiment.ps1 -Step Append -RunId $run
```

### 추가 실험 · 커밋 없이 읽기

다섯 건을 준비한 직후, 새 Group으로 아래 명령을 두 번 실행한다. `$run`은 준비 단계의 ID다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic "consumer-study-7-$run" --group "no-commit-$run" --command-property enable.auto.commit=false --command-property auto.offset.reset=earliest --max-messages 5 --timeout-ms 20000
```

매번 처음 다섯 건을 받는지 확인한다. 실제 수동 커밋은 Java Consumer에서 처리 성공 후 `commitSync()` 또는 `commitAsync()`를 호출해야 한다. 콘솔 명령은 자동 커밋을 끈 경우의 동작을 보여 준다.

## 5. 실험 결과

원문에서 `CURRENT-OFFSET=5`, `LOG-END-OFFSET=5`, `LAG=0`은 정상적으로 커밋했을 때의 예상값이다. 실제 그룹 조회 출력과 재시작 후 출력은 확인 필요하다. 실행 시 `Describe`의 세 값과 재시작 후 `event-6` 출력 여부를 비교한다.

## 6. 결과 분석

Fetch는 Consumer가 요청한다. Position은 클라이언트에서 다음에 읽을 위치이고, Committed Offset은 재시작에 쓰는 그룹의 저장 위치다. `auto.offset.reset`의 `earliest`, `latest`, `none`은 유효한 커밋이 없을 때 각각 가장 오래된 위치, 로그 끝, 예외를 선택한다.

## 7. 실험 한계 및 주의사항

Console Consumer의 출력과 애플리케이션의 처리 완료 시점은 다를 수 있다. Auto Commit은 poll과 종료 타이밍에 영향을 받는다. 적절한 수동 커밋 시점은 처리 실패 시 재전송과 중복 처리 여부에 영향을 준다.

## 8. 관련 Velog 글

[Kafka 시리즈 7편](https://velog.io/@sbddjt/Kafka-Consumer%EB%8A%94-%EB%A9%94%EC%8B%9C%EC%A7%80%EB%A5%BC-%EC%96%B4%EB%96%BB%EA%B2%8C-%EC%9D%BD%EC%9D%84%EA%B9%8C)
