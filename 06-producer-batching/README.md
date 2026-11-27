# 6편 · Producer Batching

## 1. 실험 목적

전송 속도를 제한한 상태에서 `linger.ms`가 디스크의 Record Batch와 전송 지연에 미치는 영향을 확인한다.

## 2. 실험 환경

Windows PowerShell, Docker Desktop의 Linux 컨테이너, Apache Kafka 4.3.1, KRaft 단일 Broker. 컨테이너 안의 Kafka CLI는 `localhost:9092`로 접속한다. 조건별 Partition과 복제 계수 각 1, 3,000건, 값 100B, 최대 300 records/s, `batch.size=16384`, `acks=all`.

## 3. 가설

50ms 대기를 허용하면 Batch당 Record가 늘고 Batch 수는 줄어든다. 추가 대기 시간이 평균 지연에 반영될 수 있다.

## 4. 실험 방법 및 실행 명령어

### 원문 명령

기존 Topic이 있으면 새 이름을 사용하고 로그 경로도 함께 바꾼다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --create --topic producer-linger-0 --partitions 1 --replication-factor 1
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --create --topic producer-linger-50 --partitions 1 --replication-factor 1
docker compose exec kafka /opt/kafka/bin/kafka-producer-perf-test.sh --topic producer-linger-0 --num-records 3000 --record-size 100 --throughput 300 --producer-props bootstrap.servers=localhost:9092 acks=all batch.size=16384 linger.ms=0
docker compose exec kafka /opt/kafka/bin/kafka-producer-perf-test.sh --topic producer-linger-50 --num-records 3000 --record-size 100 --throughput 300 --producer-props bootstrap.servers=localhost:9092 acks=all batch.size=16384 linger.ms=50
```
원문에서 사용한 PowerShell 집계는 다음과 같다.

```powershell
docker compose exec -T kafka /opt/kafka/bin/kafka-dump-log.sh --files /var/lib/kafka/data/producer-linger-0-0/00000000000000000000.log --print-data-log | Select-String "baseOffset:" | ForEach-Object { if ($_.Line -match 'count: (\d+)') { [int]$Matches[1] } } | Measure-Object -Average -Maximum -Sum
docker compose exec -T kafka /opt/kafka/bin/kafka-dump-log.sh --files /var/lib/kafka/data/producer-linger-50-0/00000000000000000000.log --print-data-log | Select-String "baseOffset:" | ForEach-Object { if ($_.Line -match 'count: (\d+)') { [int]$Matches[1] } } | Measure-Object -Average -Maximum -Sum
```

### 재현 스크립트

```powershell
.\06-producer-batching\experiment.ps1
```

4.3.1의 `--bootstrap-server`, `--command-property`로 같은 조건을 설정한다. `runs/<실행 ID>/`에 성능 테스트 원문 출력, 조건별 Batch의 Offset·레코드 수·바이트 CSV, 요약 CSV를 저장한다. 모든 로그 Segment를 순회하고 집계한 레코드가 조건별 3,000개인지 검사한다.

## 5. 실험 결과

[원문 측정 CSV](results/results.csv)에는 처리량, 지연 분포, 평균·최대 Batch 레코드 수와 첫 10개 Batch의 레코드 수가 있다. 0ms의 첫 Batch는 82건, 9,031B였다.

## 6. 결과 분석

50ms에서 Batch 수는 2,359개에서 185개로 줄었다. 평균 지연은 3.27ms에서 28.14ms로 늘었으며, 두 조건 모두 약 300 records/s였다. 속도 상한을 둔 비교라서 최대 처리량은 이 실험으로 판단하기 어렵다. 50ms의 평상시 Batch 크기인 약 15~17건은 초당 300건과 50ms의 조합으로 설명할 수 있다.

## 7. 실험 한계 및 주의사항

초기 Batch와 P99·최대 지연은 시작 상태와 실행 타이밍에 민감하다. 원문은 50ms 첫 Batch의 바이트 크기와 조건별 평균 Batch 바이트를 공개하지 않았다. 원문의 `--producer-props`는 4.3.1에서 지원되는 사용 중단 예정 옵션이다.

## 8. 관련 Velog 글

[Kafka 시리즈 6편](https://velog.io/@sbddjt/Kafka-Producer%EB%8A%94-%EB%A9%94%EC%84%B8%EC%A7%80%EB%A5%BC-%EC%96%B4%EB%96%BB%EA%B2%8C-%EC%A0%84%EC%86%A1%ED%95%A0%EA%B9%8C)
