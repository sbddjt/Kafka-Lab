# 5편 · Storage Internals

## 1. 실험 목적

Segment의 시간·크기 기준 롤링을 관찰하고 닫힌 Segment의 Sparse Index 밀도를 비교한다.

## 2. 실험 환경

Windows PowerShell, Docker Desktop의 Linux 컨테이너, Apache Kafka 4.3.1, KRaft 단일 Broker. 컨테이너 안의 Kafka CLI는 `localhost:9092`로 접속한다. 각 Topic은 Partition 1개와 복제 계수 1을 사용한다.

## 3. 가설

Segment 크기 한도를 넘기는 Append가 발생하면 새 Segment가 생성된다. 같은 기록 패턴에서는 작은 인덱스 간격에서 Offset Index가 더 촘촘하다.

## 4. 실험 방법 및 실행 명령어

### 원문 명령과 입력

같은 이름의 Topic이 이미 있으면 새 이름을 사용하고 저장 경로의 Topic 부분도 맞춘다.

```powershell
docker compose exec kafka ls -lah /var/lib/kafka/data
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --create --topic storage-log-lab --partitions 1 --replication-factor 1 --config segment.ms=10000
docker compose exec kafka /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic storage-log-lab
```

`first-message`를 먼저 전송하고 10초 넘게 기다린 뒤 `second-message`를 전송한다. Producer를 종료하고 첫 Segment를 조회한다.

```powershell
docker compose exec kafka ls -lah /var/lib/kafka/data/storage-log-lab-0
docker compose exec kafka /opt/kafka/bin/kafka-dump-log.sh --files /var/lib/kafka/data/storage-log-lab-0/00000000000000000000.log --print-data-log
```

원문의 추가 실험은 `idx-256-lab`과 `idx-8192-lab`에 각각 `index.interval.bytes=256`, `8192`를 적용했다. 두 Topic의 `segment.bytes`는 1048576이며, `kafka-producer-perf-test.sh`로 각 6,000건(값 512B)을 보냈다. 첫 번째 닫힌 Segment의 파일 크기는 `ls -lh`로, Offset Index 항목은 `kafka-dump-log.sh`로 확인했다.

### 재현 스크립트

```powershell
.\05-storage-internals\experiment.ps1
```

공개 조건으로 실행별 Topic을 만든다. 시간 롤링은 11초 후 두 번째 메시지를 전송한다. 크기 롤링은 `segment.bytes=1048576`과 6,000건 전송으로 유도한다. 원문에서 확인이 필요한 Producer 설정에는 스크립트에서 `linger.ms=0`, `acks=all`, `compression.type=none` 및 기본 `-IndexThroughput 300`을 명시했다. 닫힌 첫 Segment의 `.log`, `.index`, `.timeindex` 크기와 인덱스 덤프 일부를 출력한다.

## 5. 실험 결과

[원문 측정 CSV](results/results.csv). 시간 롤링에서 `.log` 두 개는 81B와 82B였으며, 첫 Batch는 `baseOffset=0`, `lastOffset=0`, `count=1`, `position=0`으로 기록됐다. 크기 롤링의 첫 Segment는 두 조건 모두 약 1MiB였다. 256B와 8192B 설정의 Offset Index는 각각 14,400B와 960B였다.

## 6. 결과 분석

Offset Index는 Offset에 가까운 파일 위치를 찾고, Time Index는 Timestamp를 Offset으로 연결한다. 원문에서는 관찰된 Batch가 약 582B였고, Offset Index의 간격은 각각 1과 15였다. 실제 인덱스 항목은 Batch 경계와 기록 바이트에 영향을 받는다.

## 7. 실험 한계 및 주의사항

활성 Segment는 인덱스 공간을 미리 할당하므로 첫 번째 닫힌 Segment끼리 비교한다. 원문 결과의 근삿값은 CSV에 원문 단위로 기록했다. 정확한 Producer 옵션과 반복 측정 여부는 확인 필요하다. 파일 크기 비교로 조회 지연까지 측정할 수는 없다.

## 8. 관련 Velog 글

[Kafka 시리즈 5편](https://velog.io/@sbddjt/%EC%B9%B4%ED%94%84%EC%B9%B4%EB%8A%94-%EB%8D%B0%EC%9D%B4%ED%84%B0%EB%A5%BC-%EC%96%B4%EB%96%BB%EA%B2%8C-%EC%A0%80%EC%9E%A5%ED%95%A0%EA%B9%8C)
