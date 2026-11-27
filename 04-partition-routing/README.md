# 4편 · Partition Routing

## 1. 실험 목적

Key와 Partition의 관계, 같은 Partition 내 Offset 순서, Key 생략 시의 배치를 확인한다.

## 2. 실험 환경

Windows PowerShell, Docker Desktop의 Linux 컨테이너, Apache Kafka 4.3.1, KRaft 단일 Broker. 컨테이너 안의 Kafka CLI는 `localhost:9092`로 접속한다. Partition 3개, 복제 계수 1.

## 3. 가설

동일한 Key는 같은 Partition에 기록된다. 서로 다른 Key도 해시를 Partition 수로 나눈 나머지가 같을 수 있다.

## 4. 실험 방법 및 실행 명령어

### 원문 명령과 입력

같은 이름의 Topic이 있으면 전 명령에서 새 Topic 이름으로 바꾼다. Producer에 예시를 입력한 뒤 Ctrl+C로 종료한다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --create --topic orders-routing-lab --bootstrap-server localhost:9092 --partitions 3 --replication-factor 1
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --describe --topic orders-routing-lab --bootstrap-server localhost:9092
docker compose exec kafka /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic orders-routing-lab --property parse.key=true --property key.separator=:
```
```text
user-101:{"order_id":1001,"status":"CREATED"}
user-102:{"order_id":1002,"status":"CREATED"}
user-103:{"order_id":1003,"status":"CREATED"}
user-101:{"order_id":1001,"status":"PAID"}
user-102:{"order_id":1002,"status":"PAID"}
user-103:{"order_id":1003,"status":"PAID"}
```
```powershell
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic orders-routing-lab --from-beginning --property print.key=true --property print.partition=true --property print.offset=true
```

Consumer를 종료한 뒤 Key 없는 Producer를 열고 아래 입력을 전송한다. 다시 위 Consumer를 실행해 확인한다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic orders-routing-lab
```
```text
{"order_id":2001,"status":"CREATED"}
{"order_id":2002,"status":"CREATED"}
{"order_id":2003,"status":"CREATED"}
{"order_id":2004,"status":"CREATED"}
{"order_id":2005,"status":"CREATED"}
```

### 재현 스크립트

```powershell
.\04-partition-routing\experiment.ps1
```

실행별 Topic에서 동일한 입력을 전송한 뒤 Key, Partition, Offset을 11건 출력한다.

## 5. 실험 결과

원문에서 Partition 1의 Offset 0~3은 `user-101 CREATED`, `user-102 CREATED`, `user-101 PAID`, `user-102 PAID`였다. Partition 2의 Offset 0~1은 `user-103 CREATED`, `user-103 PAID`였다. Key 없는 주문 2001~2005는 Partition 2의 Offset 2~6에 기록됐다.

## 6. 결과 분석

기본 Key 라우팅은 직렬화한 Key의 Murmur2 해시를 사용한다. Key 없는 입력은 짧은 전송 구간에서 같은 Partition에 모일 수 있다. Offset을 비교할 때는 Partition별로 읽는다.

## 7. 실험 한계 및 주의사항

Key 없는 레코드의 Partition 및 배치는 실행마다 달라질 수 있다. 커스텀 Partitioner나 Partition 수 변경은 Key의 매핑에 영향을 준다. 재현 스크립트는 4.3.1의 `--reader-property`, `--formatter-property`를 사용한다.

## 8. 관련 Velog 글

[Kafka 시리즈 4편](https://velog.io/@sbddjt/%EB%A9%94%EC%8B%9C%EC%A7%80%EB%8A%94-%EC%96%B4%EB%96%A4-%ED%8C%8C%ED%8B%B0%EC%85%98%EC%97%90-%EC%A0%80%EC%9E%A5%EB%90%A0%EA%B9%8C)
