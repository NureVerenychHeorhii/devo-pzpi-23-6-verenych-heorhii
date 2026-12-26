#!/usr/bin/env bash
# Розгортання Blue-Green: перевірка, прогрів кешу, перемикання, нагляд і відкочування.
# Використання: ./deploy.sh <образ:тег>
set -euo pipefail
cd "$(dirname "$0")"
IMAGE=${1:?Вкажіть образ, наприклад news:v2}
NET=news-net; PROXY=news-proxy; LIVE=$PWD/live
HEALTH_TRIES=${HEALTH_TRIES:-10}      # спроб перевірки /health, пауза 1 с
WATCH_REQUESTS=${WATCH_REQUESTS:-20}  # запитів після перемикання
MAX_LATENCY_MS=${MAX_LATENCY_MS:-300}
log() { printf '%s  %s\n' "$(date +%T)" "$*"; }
inside() { docker exec "$PROXY" wget -q -T 3 -O - "$1"; }

switch_to() {  # $1: колір, на який іде трафік
  printf 'upstream news { server news-%s:8000; }\nmap "" $color { default %s; }\n' "$1" "$1" > "$LIVE/upstream.conf"
  docker exec "$PROXY" nginx -t -q && docker exec "$PROXY" nginx -s reload 2>/dev/null
  echo "$1" > "$LIVE/active"
}

mkdir -p "$LIVE"; docker network inspect "$NET" >/dev/null 2>&1 || docker network create "$NET" >/dev/null
OLD=$(cat "$LIVE/active" 2>/dev/null || true)
NEW=blue; [ "$OLD" = blue ] && NEW=green
log "активний: ${OLD:-немає}, розгортається: $NEW, образ: $IMAGE"

docker rm -f "news-$NEW" >/dev/null 2>&1 || true
docker run -d --name "news-$NEW" --network "$NET" ${APP_BROKEN:+-e APP_BROKEN=$APP_BROKEN} -e APP_VERSION="${IMAGE#*:}" "$IMAGE" >/dev/null
if ! docker inspect "$PROXY" >/dev/null 2>&1; then
  printf 'upstream news { server news-%s:8000; }\nmap "" $color { default %s; }\n' "$NEW" "$NEW" > "$LIVE/upstream.conf"
  docker run -d --name "$PROXY" --network "$NET" -p 8090:80 -v "$PWD/nginx:/etc/nginx/conf.d:ro" -v "$LIVE:/etc/nginx/live:ro" nginx:alpine >/dev/null 2>&1; sleep 1
fi

ok=; for i in $(seq "$HEALTH_TRIES"); do
  if inside "http://news-$NEW:8000/health" >/dev/null 2>&1; then ok=1; break; fi; sleep 1
done
if [ -z "$ok" ]; then
  log "ПОМИЛКА: /health не відповів 200 за $HEALTH_TRIES спроб, трафік не перемикався"
  docker rm -f "news-$NEW" >/dev/null; exit 1
fi
log "/health: $(inside "http://news-$NEW:8000/health")"

inside "http://news-$NEW:8000/warmup" >/dev/null
inside "http://news-$NEW:8000/" | grep -q '"cache":"HIT"' || { log "ПОМИЛКА: кеш не прогрівся"; docker rm -f "news-$NEW" >/dev/null; exit 1; }
log "кеш прогріто, перша сторінка віддається з кешу"

switch_to "$NEW"; sleep 1; log "трафік перемкнено на $NEW"

errors=0; slow=0
for i in $(seq "$WATCH_REQUESTS"); do
  read -r code time < <(curl -s -o /dev/null -w '%{http_code} %{time_total}\n' http://localhost:8090/)
  ms=$(awk -v t="$time" 'BEGIN { printf "%d", t * 1000 }')
  [ "$code" -ge 500 ] && errors=$((errors + 1)); [ "$ms" -gt "$MAX_LATENCY_MS" ] && slow=$((slow + 1)); sleep 0.1
done
log "нагляд: запитів $WATCH_REQUESTS, помилок 5xx $errors, повільніших за $MAX_LATENCY_MS мс $slow"
if [ "$errors" -gt 0 ] || [ "$slow" -gt $((WATCH_REQUESTS / 10)) ]; then
  if [ -n "$OLD" ]; then switch_to "$OLD"; log "ВІДКОЧУВАННЯ: трафік повернуто на $OLD"; fi
  docker stop "news-$NEW" >/dev/null; exit 1
fi
log "успіх: активний $NEW${OLD:+, попередній $OLD лишається запущеним для відкочування}"
