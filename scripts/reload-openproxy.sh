#!/bin/bash

# OpenProxy 설정 reload 스크립트
# 모든 OpenProxy 인스턴스의 설정을 reload합니다.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== OpenProxy 설정 Reload ==="
echo ""

# SIGHUP 시그널 전송으로 설정 reload
echo "1. OpenProxy 인스턴스 reload 중..."
for proxy in openproxy1 openproxy2; do
    if docker ps --format '{{.Names}}' | grep -q "^${proxy}$"; then
        echo "   - ${proxy}..."
        # OpenProxy 프로세스에 SIGHUP 전송
        if docker exec ${proxy} pkill -SIGHUP openproxy 2>&1; then
            echo "     ✓ ${proxy} reload 완료"
            sleep 1
        else
            echo "     ✗ ${proxy} reload 실패 (프로세스를 찾을 수 없음)"
        fi
    else
        echo "   - ${proxy}: 실행 중이 아님 (건너뜀)"
    fi
done
echo ""

# 프로세스 상태 확인
echo "2. OpenProxy 프로세스 상태 확인..."
for proxy in openproxy1 openproxy2; do
    if docker ps --format '{{.Names}}' | grep -q "^${proxy}$"; then
        echo "   - ${proxy}:"
        docker exec ${proxy} ps aux | grep openproxy | grep -v grep || echo "     (프로세스 정보 없음)"
    fi
done
echo ""

echo "=== Reload 완료 ==="
echo "팁: 로그를 확인하려면 'docker logs openproxy1' 또는 'docker logs openproxy2'를 실행하세요."
