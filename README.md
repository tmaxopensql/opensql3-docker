# OpenSQL3 Docker Compose HA 환경

OpenSQL3 고가용성(HA) 환경을 Docker Compose로 구성하는 프로젝트입니다.

## 개요

이 프로젝트는 Patroni 기반의 OpenSQL3 클러스터와 함께 etcd, OpenProxy, Barman을 포함한 완전한 HA 환경을 제공합니다.

### 주요 기능

- **고가용성**: Patroni를 통한 자동 페일오버 지원
- **로드 밸런싱**: OpenProxy를 통한 커넥션 풀링 및 부하 분산
- **백업 관리**: Barman을 통한 자동 백업 및 복구 지원
- **쉬운 배포**: Docker Compose 기반의 간편한 구성 및 관리

### 사용 Docker 이미지

모든 이미지는 Docker Hub에서 제공되며, 별도의 빌드 없이 즉시 사용 가능합니다:

| 구성 요소 | 이미지 | 버전 | 설명 |
|---------|--------|------|------|
| OpenSQL | `tmaxopensql/postgresql` | 3.16.9.2 | Patroni HA 지원 PostgreSQL |
| etcd | `tmaxopensql/etcd` | 3.16.9.1 | 분산 설정 저장소 |
| OpenProxy | `tmaxopensql/openproxy` | 3.16.9.1 | 커넥션 풀러 및 로드 밸런서 |
| Barman | `tmaxopensql/barman` | 3.16.9.1 | 백업 관리자 |

> 이미지 버전은 [.env](.env.example) 파일에서 변경 가능합니다.

### 구성 요소

- **etcd (3노드)**: Patroni의 DCS(Distributed Configuration Store)로 클러스터 상태 관리
- **OpenSQL + Patroni (3노드)**: 자동 페일오버를 지원하는 PostgreSQL HA 클러스터
- **OpenProxy (2인스턴스)**: 커넥션 풀링 및 로드 밸런싱
- **Barman**: 백업 및 WAL 아카이빙 관리

## 디렉터리 구조

```
opensql3-docker/
├── .env.example                # 환경 변수 예제 파일
├── .env                        # 환경 변수 파일 (git에서 제외)
├── .gitignore                  # Git 제외 파일 목록
├── docker-compose.yml          # Docker Compose 메인 설정
├── README.md                   # 이 문서
├── scripts/
│   └── generate-configs.sh     # 설정 파일 생성 스크립트
├── patroni/
│   └── patroni.yml             # Patroni 설정 파일 (모든 PG 노드에서 공유)
├── openproxy/
│   ├── openproxy-1.toml.template  # OpenProxy 1번 템플릿
│   ├── openproxy-2.toml.template  # OpenProxy 2번 템플릿
│   ├── openproxy-1.toml        # 생성된 설정 파일 (git에서 제외)
│   └── openproxy-2.toml        # 생성된 설정 파일 (git에서 제외)
├── barman/
│   ├── barman.conf.template    # Barman 설정 템플릿
│   ├── barman.pgpass.template  # Barman 인증 정보 템플릿
│   ├── barman.conf             # 생성된 설정 파일 (git에서 제외)
│   ├── barman.pgpass           # 생성된 인증 파일 (git에서 제외)
│   └── barman.cron             # Barman cron 작업 설정
└── license1.xml, license2.xml, license3.xml  # 각 PG 노드용 라이센스
```

## 빠른 시작 (Quick Start)

### 사전 요구사항

- Docker Engine 20.10 이상
- Docker Compose v2.0 이상
- OpenSQL 라이센스 파일 (각 노드당 1개, 총 3개)

### 설치 및 실행

```bash
# 1. 저장소 클론
git clone <repository-url>
cd opensql3-docker

# 2. 환경 변수 설정
cp .env.example .env
vim .env  # 필요한 경우 비밀번호 및 포트 수정

# 3. 라이센스 파일 준비
# license1.xml, license2.xml, license3.xml 파일을 프로젝트 루트에 배치

# 4. 설정 파일 생성
./scripts/generate-configs.sh

# 5. 클러스터 시작
docker-compose up -d

# 6. 상태 확인
./scripts/check-status.sh
```

### 데이터베이스 접속

```bash
# OpenProxy를 통한 접속 (권장)
psql -h localhost -p 6432 -U opensql -d postgres

# 직접 노드 접속 (컨테이너 내부)
docker exec -it pg-1 psql -U opensql -d postgres
```

## 상세 설정 가이드

### 1. 환경 변수 설정

[.env.example](.env.example) 파일을 `.env`로 복사하고 다음 항목들을 확인/수정합니다:

```bash
# 이미지 버전 (프로덕션에서는 latest 금지)
POSTGRESQL_IMAGE=tmaxopensql/postgresql:3.16.9.2
ETCD_IMAGE=tmaxopensql/etcd:3.16.9.1
OPENPROXY_IMAGE=tmaxopensql/openproxy:3.16.9.1
BARMAN_IMAGE=tmaxopensql/barman:3.16.9.1

# 인증 정보 (프로덕션에서는 반드시 변경)
POSTGRES_SUPERUSER_PASSWORD=opensql
PATRONI_REPLICATION_PASSWORD=patroni_repl
OPENPROXY_ADMIN_PASSWORD=postgres

# 외부 접속 포트
OPENPROXY_PORT_1=6432
OPENPROXY_PORT_2=6433
```

### 2. 설정 파일 생성

`generate-configs.sh` 스크립트는 템플릿에서 실제 설정 파일을 생성합니다:

```bash
./scripts/generate-configs.sh
```

생성되는 파일:
- `openproxy/openproxy-1.toml`, `openproxy-2.toml`
- `barman/barman.conf`, `barman/barman.pgpass`

### 3. 라이센스 파일

각 PostgreSQL 노드는 개별 라이센스 파일이 필요합니다:

```
프로젝트루트/
├── license1.xml  → pg-1 노드용
├── license2.xml  → pg-2 노드용
└── license3.xml  → pg-3 노드용
```

### 4. 클러스터 시작 및 확인

```bash
# 이미지 사전 다운로드 (선택사항)
docker-compose pull

# 클러스터 시작
docker-compose up -d

# 전체 상태 확인
./scripts/check-status.sh

# 또는 개별 확인
docker-compose ps                                                    # 컨테이너 상태
docker exec etcd1 etcdctl member list -w table                      # etcd 클러스터
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml list  # Patroni 클러스터
```

## 운영 가이드

### 환경 변수 변경

설정을 변경하려면 `.env` 파일을 수정한 후 설정을 재생성합니다:

```bash
# 1. .env 파일 수정
vim .env

# 2. 설정 파일 재생성
./scripts/generate-configs.sh

# 3. 컨테이너 재시작 (필요한 경우)
docker-compose up -d
```

**주요 환경 변수 카테고리**:
- **이미지 버전**: `POSTGRESQL_IMAGE`, `ETCD_IMAGE`, `OPENPROXY_IMAGE`, `BARMAN_IMAGE`
- **인증 정보**: `POSTGRES_SUPERUSER_PASSWORD`, `PATRONI_REPLICATION_PASSWORD`, `OPENPROXY_ADMIN_PASSWORD`
- **네트워크**: `SUBNET`, `GATEWAY`
- **포트**: `OPENPROXY_PORT_1`, `OPENPROXY_PORT_2`, `POSTGRES_PORT`
- **노드명**: `PG_NODE1`, `PG_NODE2`, `PG_NODE3`

### 설정 파일 동적 리로드

대부분의 설정은 컨테이너 재시작 없이 동적으로 리로드할 수 있습니다.

#### Patroni 설정 리로드

```bash
# patroni.yml 수정 후
vim patroni/patroni.yml

# 모든 노드에 리로드 적용
./scripts/reload-patroni.sh

# 또는 개별 노드
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml reload --force
```

> **주의**: PostgreSQL 파라미터 중 일부는 재시작이 필요할 수 있습니다.

#### OpenProxy 설정 리로드

```bash
# openproxy.toml 수정 후
vim openproxy/openproxy-1.toml

# 리로드 적용
./scripts/reload-openproxy.sh

# 또는 개별 인스턴스
docker exec openproxy1 killall -SIGHUP openproxy
```

#### Barman 설정

Barman 설정은 다음 cron 작업 실행 시 자동 적용되며, 즉시 적용하려면:

```bash
vim barman/barman.conf
docker exec barman barman check opensql
```

### 유틸리티 스크립트

| 스크립트 | 설명 |
|---------|------|
| [generate-configs.sh](scripts/generate-configs.sh) | 템플릿에서 설정 파일 생성 |
| [check-status.sh](scripts/check-status.sh) | 전체 클러스터 상태 확인 |
| [reload-patroni.sh](scripts/reload-patroni.sh) | Patroni 설정 리로드 |
| [reload-openproxy.sh](scripts/reload-openproxy.sh) | OpenProxy 설정 리로드 |

### 주요 포트

| 포트 | 구성 요소 | 접근 범위 | 설명 |
|------|----------|----------|------|
| 6432 | OpenProxy-1 | 외부 | 애플리케이션 접속용 (권장) |
| 6433 | OpenProxy-2 | 외부 | 애플리케이션 접속용 (백업) |
| 5432 | PostgreSQL | 내부 | OpenSQL 데이터베이스 포트 |
| 8008 | Patroni | 내부 | Patroni REST API |
| 2379 | etcd | 내부 | etcd 클라이언트 포트 |
| 2380 | etcd | 내부 | etcd 피어 통신 포트 |

> 외부 포트는 `.env` 파일에서 변경 가능합니다.

### 클러스터 관리

#### 페일오버 테스트

```bash
# Leader 노드 확인
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml list

# 수동 페일오버
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml failover

# Leader 노드 중지하여 자동 페일오버 테스트
docker stop pg-1
docker exec pg-2 patronictl -c /home/opensql/patroni/patroni.yml list
```

## 문제 해결 (Troubleshooting)

### 상태 확인 명령어

```bash
# 전체 클러스터 상태
./scripts/check-status.sh

# Patroni 클러스터 상세 정보
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml list
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml topology

# etcd 클러스터 상태
docker exec etcd1 etcdctl member list -w table
docker exec etcd1 etcdctl endpoint health -w table
```

### 로그 확인

```bash
# 컨테이너 로그 확인
docker logs pg-1           # Patroni
docker logs openproxy1     # OpenProxy
docker logs barman         # Barman
docker logs etcd1          # etcd

# 실시간 로그 모니터링
docker logs -f pg-1

# 최근 100줄만 확인
docker logs --tail 100 pg-1
```

### 일반적인 문제

#### 1. 클러스터가 시작되지 않음

```bash
# etcd가 먼저 정상 실행되어야 함
docker-compose ps
docker exec etcd1 etcdctl endpoint health

# 필요시 etcd만 재시작
docker-compose restart etcd1 etcd2 etcd3
```

#### 2. Patroni가 Leader를 선출하지 못함

```bash
# DCS 연결 확인
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml list

# etcd에서 Patroni 정보 확인
docker exec etcd1 etcdctl get --prefix /opensql/

# 필요시 클러스터 초기화 재시도
docker-compose down
docker volume rm opensql3-docker_pg_data_1 opensql3-docker_pg_data_2 opensql3-docker_pg_data_3
docker-compose up -d
```

#### 3. OpenProxy 연결 실패

```bash
# OpenProxy 프로세스 확인
docker exec openproxy1 ps aux | grep openproxy

# 설정 파일 확인
docker exec openproxy1 cat /etc/openproxy/openproxy.toml

# 재시작
docker-compose restart openproxy1 openproxy2
```

#### 4. 라이센스 오류

```bash
# 라이센스 파일이 올바르게 마운트되었는지 확인
docker exec pg-1 ls -la /home/opensql/license/
docker exec pg-1 cat /home/opensql/license/license.xml

# 라이센스 파일 권한 확인
ls -la license*.xml
```

### 설정 파일 문법 검증

```bash
# Patroni YAML 문법 검사
docker exec pg-1 python3 -c "import yaml; yaml.safe_load(open('/home/opensql/patroni/patroni.yml'))"

# OpenProxy TOML 확인
docker exec openproxy1 cat /etc/openproxy/openproxy.toml
```

## 데이터 영속성 및 볼륨

### Docker 볼륨

데이터는 다음 Docker 볼륨에 영구 저장됩니다:

| 볼륨명 | 용도 | 저장 내용 |
|--------|------|----------|
| `etcd_1`, `etcd_2`, `etcd_3` | etcd 데이터 | 클러스터 설정 및 상태 정보 |
| `pg_data_1`, `pg_data_2`, `pg_data_3` | PostgreSQL 데이터 | 데이터베이스 파일 |
| `pg_barman` | Barman 백업 | 백업 파일 및 WAL 아카이브 |

### 볼륨 관리

```bash
# 볼륨 목록 확인
docker volume ls | grep opensql3-docker

# 볼륨 상세 정보
docker volume inspect opensql3-docker_pg_data_1

# 볼륨 크기 확인
docker system df -v | grep opensql3-docker
```

### 데이터 초기화

> **경고**: 다음 명령어는 모든 데이터를 삭제합니다.

```bash
# 클러스터 중지 및 볼륨 삭제
docker-compose down -v

# 특정 볼륨만 삭제
docker volume rm opensql3-docker_pg_data_1
```

### 백업 및 복구

#### 데이터 볼륨 백업

```bash
# 볼륨 백업 (tar 아카이브로 저장)
docker run --rm -v opensql3-docker_pg_data_1:/data -v $(pwd):/backup \
  ubuntu tar czf /backup/pg_data_1_backup.tar.gz -C /data .
```

#### Barman을 통한 백업

```bash
# 자동 백업 (cron 설정)
docker exec barman cat /etc/cron.d/barman

# 수동 백업
docker exec barman barman backup opensql

# 백업 목록 및 크기 확인
docker exec barman barman list-backup opensql --with-size
```

## 참고 자료

### 공식 문서

- [Patroni Documentation](https://patroni.readthedocs.io/)
- [etcd Documentation](https://etcd.io/docs/)
- [Barman Documentation](https://docs.pgbarman.org/)

### 관련 링크

- [PostgreSQL High Availability](https://www.postgresql.org/docs/current/high-availability.html)
- [Docker Compose Reference](https://docs.docker.com/compose/compose-file/)

## 라이센스

이 프로젝트는 OpenSQL 라이센스 정책을 따릅니다. 각 노드에 유효한 라이센스 파일이 필요합니다.
