#!/bin/bash

# 전체 클러스터 상태 확인 스크립트

set -e

echo "=== OpenSQL3 클러스터 상태 확인 ==="
echo ""

# Docker Compose 서비스 상태
echo "1. Docker Compose 서비스 상태"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker-compose ps
echo ""

# etcd 클러스터 상태
echo "2. etcd 클러스터 상태"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if docker ps --format '{{.Names}}' | grep -q "^etcd1$"; then
    docker exec etcd1 etcdctl member list -w table 2>/dev/null || echo "etcd 클러스터 상태 확인 실패"
else
    echo "etcd1 컨테이너가 실행 중이 아닙니다."
fi
echo ""

# Patroni 클러스터 상태
echo "3. Patroni 클러스터 상태"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if docker ps --format '{{.Names}}' | grep -q "^pg-1$"; then
    docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml list 2>/dev/null || echo "Patroni 클러스터 상태 확인 실패"
    echo ""
    echo "토폴로지:"
    docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml topology 2>/dev/null || echo "토폴로지 확인 실패"
else
    echo "pg-1 컨테이너가 실행 중이 아닙니다."
fi
echo ""

# OpenProxy 상태
echo "4. OpenProxy 인스턴스 상태"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
for proxy in openproxy1 openproxy2; do
    if docker ps --format '{{.Names}}' | grep -q "^${proxy}$"; then
        echo "   ${proxy}:"
        docker exec ${proxy} ps aux | grep openproxy | grep -v grep | head -1 || echo "     프로세스 없음"
    else
        echo "   ${proxy}: 실행 중이 아님"
    fi
done
echo ""

# Barman 상태
echo "5. Barman 백업 상태"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if docker ps --format '{{.Names}}' | grep -q "^barman$"; then
    docker exec barman barman check opensql 2>/dev/null || echo "Barman 상태 확인 실패"
    echo ""
    echo "복제 상태:"
    docker exec barman barman replication-status opensql 2>/dev/null || echo "복제 상태 확인 실패"
else
    echo "barman 컨테이너가 실행 중이 아닙니다."
fi
echo ""

# Docker 볼륨 상태
echo "6. Docker 볼륨 상태"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
docker volume ls | grep opensql3-docker || echo "볼륨 없음"
echo ""

echo "=== 상태 확인 완료 ==="
