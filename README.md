# Kafka Lab

Kafka의 메시지 라우팅, 디스크 저장 구조, Producer 배치, Consumer Offset을 Docker 환경에서 관찰하는 실습 저장소다. 원문에 공개된 관측값은 각 편의 README와 `results/`에 기록한다.

## 시리즈와 실험

| 편 | 주제 | 자료 |
| --- | --- | --- |
| 01 | 카프카는 왜 필요할까? | [Velog](https://velog.io/@sbddjt/%EC%B9%B4%ED%94%84%EC%B9%B4%EB%8A%94-%EC%99%9C-%ED%95%84%EC%9A%94%ED%95%A0%EA%B9%8C) |
| 02 | 카프카는 어떻게 구성될까? | [Velog](https://velog.io/@sbddjt/%EC%B9%B4%ED%94%84%EC%B9%B4%EB%8A%94-%EC%96%B4%EB%96%BB%EA%B2%8C-%EA%B5%AC%EC%84%B1%EB%90%A0%EA%B9%8C) |
| 03 | Kafka 실행 환경 | [실습](03-kafka-setup/README.md) · [Velog](https://velog.io/@sbddjt/%EC%B9%B4%ED%94%84%EC%B9%B4%EB%A5%BC-%EC%A7%81%EC%A0%91-%EC%8B%A4%ED%96%89%ED%95%98%EB%A0%A4%EB%A9%B4) |
| 04 | Partition Routing | [실습](04-partition-routing/README.md) · [Velog](https://velog.io/@sbddjt/%EB%A9%94%EC%8B%9C%EC%A7%80%EB%8A%94-%EC%96%B4%EB%96%A4-%ED%8C%8C%ED%8B%B0%EC%85%98%EC%97%90-%EC%A0%80%EC%9E%A5%EB%90%A0%EA%B9%8C) |
| 05 | Storage Internals | [실습](05-storage-internals/README.md) · [Velog](https://velog.io/@sbddjt/%EC%B9%B4%ED%94%84%EC%B9%B4%EB%8A%94-%EB%8D%B0%EC%9D%B4%ED%84%B0%EB%A5%BC-%EC%96%B4%EB%96%BB%EA%B2%8C-%EC%A0%80%EC%9E%A5%ED%95%A0%EA%B9%8C) |
| 06 | Producer Batching | [실습](06-producer-batching/README.md) · [Velog](https://velog.io/@sbddjt/Kafka-Producer%EB%8A%94-%EB%A9%94%EC%84%B8%EC%A7%80%EB%A5%BC-%EC%96%B4%EB%96%BB%EA%B2%8C-%EC%A0%84%EC%86%A1%ED%95%A0%EA%B9%8C) |
| 07 | Consumer Offset | [실습](07-consumer-offset/README.md) · [Velog](https://velog.io/@sbddjt/Kafka-Consumer%EB%8A%94-%EB%A9%94%EC%8B%9C%EC%A7%80%EB%A5%BC-%EC%96%B4%EB%96%BB%EA%B2%8C-%EC%9D%BD%EC%9D%84%EA%B9%8C) |

[Velog Kafka 시리즈 전체 보기](https://velog.io/@sbddjt/series/Kafka)

## 실행 환경

Windows의 PowerShell과 Docker Desktop Linux 엔진, Docker Compose v2를 사용한다. Broker 이미지는 `apache/kafka:4.3.1`이다. Kafka CLI는 컨테이너에 포함되어 있다. 호스트 접속 주소는 `localhost:9092`, Compose 네트워크의 다른 컨테이너에서 사용하는 주소는 `kafka:19092`다. 9092 포트는 Windows의 루프백에 바인딩한다.

## 시작하기

저장소 루트에서 실행한다. `--list`가 성공하면 각 편의 절차를 따라간다. 기동 직후 연결에 실패하면 Broker 로그를 확인하고 다시 호출한다.

```powershell
docker info
docker compose config --quiet
docker compose up -d
docker compose ps
docker compose exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list
```

- 03편은 README의 대화형 절차를 실행한다. 04~07편은 원문 명령과 별도로 작성한 `experiment.ps1`을 제공한다.
- 원문 명령을 여러 번 실행할 때는 예전 데이터가 섞이지 않도록 Topic 이름을 모든 명령에서 일관되게 바꾼다. 07편은 Group도 함께 바꾼다. 재현 스크립트는 실행별 Topic을 생성하고, 07편의 단계들은 같은 `RunId`를 공유한다.
- 종료할 때는 `docker compose down`을 사용하면 명명된 볼륨이 유지된다. 기존 Compose 환경과 격리하려면 별도 프로젝트를 사용하고 포트 충돌을 먼저 해소한다.
- 다음 편은 `NN-주제/`에 README와 필요한 스크립트를 추가한다. 공통 CLI 호출은 `scripts/lab.ps1`을 사용하고, 새 측정 산출물은 Git에서 제외하는 `runs/`에 저장할 수 있다.

Kafka 4.3.1 [공식 배포 목록](https://kafka.apache.org/community/downloads/)과 [태그 소스](https://github.com/apache/kafka/tree/4.3.1).

## 검증 상태

- Compose 구성 검사 `docker compose config --quiet` 통과
- PowerShell 파서 검사 통과. `04`~`07` 실습 스크립트 4개와 공통 스크립트 1개
- Docker 명령을 모의 응답으로 대체한 스크립트 흐름 검사 통과. 06편의 Batch 집계와 07편의 단계별 호출 포함
- Kafka 4.3.1 태그 소스에서 주요 CLI 옵션과 Batch 덤프 필드 확인
- Docker Desktop의 Linux 엔진 접근 권한이 없어 Broker 기동과 Kafka 실습의 실제 실행 검증은 수행하지 못했다.
