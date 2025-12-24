#!/bin/bash

# Patroni 설정 reload 스크립트
# 모든 Patroni 노드의 설정을 reload합니다.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== Patroni 설정 Reload ==="
echo ""

# 컨테이너 실행 여부 확인
if ! docker ps --format '{{.Names}}' | grep -q "^pg-1$"; then
    echo "오류: pg-1 컨테이너가 실행 중이 아닙니다."
    exit 1
fi

# Patroni 설정 파일 YAML 문법 검증
echo "1. 설정 파일 검증 중..."
if docker exec pg-1 python3 -c "import yaml; yaml.safe_load(open('/home/opensql/patroni/patroni.yml'))" 2>/dev/null; then
    echo "   ✓ patroni.yml 문법 검증 완료"
else
    echo "   ✗ patroni.yml 문법 오류 발견!"
    exit 1
fi
echo ""

# 각 노드에 reload 요청
echo "2. Patroni 노드 설정 reload 중..."
for node in pg-1 pg-2 pg-3; do
    if docker ps --format '{{.Names}}' | grep -q "^${node}$"; then
        echo "   - ${node}..."
        if docker exec ${node} patronictl -c /home/opensql/patroni/patroni.yml reload opensql ${node} --force 2>&1; then
            echo "     ✓ ${node} reload 완료"
        else
            echo "     ✗ ${node} reload 실패"
        fi
    else
        echo "   - ${node}: 실행 중이 아님 (건너뜀)"
    fi
done
echo ""

# 클러스터 상태 확인
echo "3. Patroni 클러스터 상태 확인..."
docker exec pg-1 patronictl -c /home/opensql/patroni/patroni.yml list
echo ""

echo "=== Reload 완료 ==="
