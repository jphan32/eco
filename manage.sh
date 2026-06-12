#!/usr/bin/env bash
#
# 에코 씨앗 성향 테스트 — 컨테이너 관리 스크립트
#
#   ./manage.sh start     이미지 빌드 후 백그라운드 기동
#   ./manage.sh stop      컨테이너 정지 및 제거
#   ./manage.sh restart   재빌드 후 재기동 (index.html 변경분 반영)
#   ./manage.sh status    상태 확인
#   ./manage.sh logs      로그 추적 (Ctrl+C 로 종료)
#
# 호스트 포트는 ECO_PORT 로 지정 (기본 8080):
#   ECO_PORT=9000 ./manage.sh start
#
set -euo pipefail

# 스크립트가 위치한 디렉터리에서 동작 (어디서 실행해도 동일)
cd "$(dirname "$0")"

PORT="${ECO_PORT:-8080}"
URL="http://localhost:${PORT}"

# docker compose v2 (plugin) 우선, 없으면 legacy docker-compose 사용
if docker compose version >/dev/null 2>&1; then
  DC=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  DC=(docker-compose)
else
  echo "오류: 'docker compose' / 'docker-compose' 를 찾을 수 없습니다. Docker 설치/실행을 확인하세요." >&2
  exit 1
fi

# Docker 데몬 동작 확인
if ! docker info >/dev/null 2>&1; then
  echo "오류: Docker 데몬에 연결할 수 없습니다. Docker Desktop 실행 여부를 확인하세요." >&2
  exit 1
fi

start() {
  echo "▶ 빌드 후 기동... (포트 ${PORT})"
  ECO_PORT="$PORT" "${DC[@]}" up -d --build
  echo "✔ 기동 완료 → ${URL}"
}

stop() {
  echo "■ 정지 및 제거..."
  ECO_PORT="$PORT" "${DC[@]}" down
  echo "✔ 정지 완료"
}

restart() {
  echo "↻ 재빌드 후 재기동..."
  ECO_PORT="$PORT" "${DC[@]}" down
  ECO_PORT="$PORT" "${DC[@]}" up -d --build
  echo "✔ 재기동 완료 → ${URL}"
}

status() {
  ECO_PORT="$PORT" "${DC[@]}" ps
}

logs() {
  ECO_PORT="$PORT" "${DC[@]}" logs -f
}

case "${1:-}" in
  start)   start   ;;
  stop)    stop    ;;
  restart) restart ;;
  status)  status  ;;
  logs)    logs    ;;
  *)
    echo "사용법: $0 {start|stop|restart|status|logs}" >&2
    echo "  ECO_PORT 환경변수로 호스트 포트 지정 가능 (기본 8080)" >&2
    exit 1
    ;;
esac
