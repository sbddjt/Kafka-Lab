# 3편 · Kafka 실행 환경

## 1. 실험 목적

Broker와 Controller를 한 노드에 구성하고, 주문 Topic을 생성해 전송과 재조회를 확인한다.

## 2. 실험 환경

Windows PowerShell, Docker Desktop의 Linux 컨테이너, Apache Kafka 4.3.1, KRaft 단일 Broker. 컨테이너 안의 Kafka CLI는 `localhost:9092`로 접속한다. 기본 Compose의 Named Volume은 `/var/lib/kafka/data`에 마운트된다.

## 3. 가설

정상 기동한 Broker에 주문 이벤트를 보내면 새 Consumer가 같은 로그를 처음부터 읽을 수 있다.

## 4. 실험 방법 및 실행 명령어

### 원문 Compose와 명령

루트 Compose는 원문 환경변수와 볼륨 경로를 사용한다. 프로젝트 이름을 고정했고 호스트 포트는 루프백으로 제한했다. 저장소 루트에서 실행한다.

```powershell
docker compose config
docker compose up -d
docker compose ps -a
docker compose logs --tail=50 kafka
```
```powershell
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --create --topic orders --bootstrap-server localhost:9092 --partitions 3 --replication-factor 1
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --describe --topic orders --bootstrap-server localhost:9092
```

기존 `orders`가 있으면 아래 명령을 실행하기 전에 모든 Topic 참조를 새 이름으로 바꾼다. Producer를 열고 입력을 붙여넣은 뒤 Ctrl+C로 종료한다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-console-producer.sh --bootstrap-server localhost:9092 --topic orders --property parse.key=true --property key.separator=:
```
```text
user-101:{"order_id":1001,"status":"CREATED"}
user-102:{"order_id":1002,"status":"CREATED"}
user-101:{"order_id":1001,"status":"PAID"}
```

Consumer를 실행하고 세 줄을 확인한 뒤 Ctrl+C로 종료한다. 다음 명령으로 새 Consumer를 열어 재조회한다.

```powershell
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic orders --from-beginning --property print.key=true --property print.partition=true --property print.offset=true
docker compose exec kafka /opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic orders --from-beginning --property print.key=true --property print.offset=true
```

## 5. 실험 결과

원문에서 세 이벤트는 모두 Partition 1에 기록됐으며, 입력 순서대로 Offset 0, 1, 2가 할당됐다. 새 Consumer에서도 기존 이벤트를 다시 읽었다.

## 6. 결과 분석

서로 다른 Key가 동일한 Partition으로 매핑될 수 있다. 조회 후에도 레코드는 로그의 보관 정책에 따라 남는다.

## 7. 실험 한계 및 주의사항

원문의 기동 오류는 `/tmp/kraft-combined-logs/bootstrap.checkpoint.tmp`에서 발생한 `AccessDeniedException`이다. `docker compose logs --tail=100 kafka`로 경로를 확인한다. 원문은 Named Volume의 마운트 위치와 `KAFKA_LOG_DIRS`를 `/var/lib/kafka/data`로 맞췄다. 공식 이미지 Dockerfile은 이 경로를 만들고 `appuser`에 소유권을 부여한다. 기존 볼륨의 권한이나 데이터 상태는 별도 확인이 필요하다. 원문의 `docker compose down -v`는 볼륨과 저장된 데이터를 삭제하므로 일반 종료는 `docker compose down`을 사용한다.

## 8. 관련 Velog 글

[Kafka 시리즈 3편](https://velog.io/@sbddjt/%EC%B9%B4%ED%94%84%EC%B9%B4%EB%A5%BC-%EC%A7%81%EC%A0%91-%EC%8B%A4%ED%96%89%ED%95%98%EB%A0%A4%EB%A9%B4)
