#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <prebuilt-application-image>" >&2
  exit 2
fi
for command in docker curl python3; do
  command -v "$command" >/dev/null || { echo "Missing command: $command" >&2; exit 2; }
done
docker info >/dev/null

image=$1
work_dir=$(mktemp -d "${TMPDIR:-/tmp}/modulith-smoke.XXXXXXXX")
label_key=io.github.hyunolike.modulith-smoke
run_id=${work_dir##*/}
label="$label_key=$run_id"
db_id=
app_id=
network_id=

cleanup() {
  local status=$? failed=0 containers networks id owner discovered
  trap - EXIT INT TERM
  set +e

  # Reconcile by the unique label in case a signal interrupted an ID assignment.
  containers=$(printf '%s\n' "$app_id" "$db_id")
  if discovered=$(docker ps -aq --no-trunc --filter "label=$label"); then
    containers=$(printf '%s\n%s\n' "$containers" "$discovered" | sort -u)
  else
    failed=1
  fi
  while IFS= read -r id; do
    [[ -n "$id" ]] || continue
    owner=$(docker inspect --format "{{ index .Config.Labels \"$label_key\" }}" "$id")
    if [[ "$owner" != "$run_id" ]]; then
      echo "Refusing cleanup of container with unexpected owner: $id" >&2
      failed=1
      continue
    fi
    if [[ $status -ne 0 ]]; then
      echo "--- Smoke container logs: $id ---" >&2
      docker logs --tail 150 "$id" >&2
    fi
    docker rm -fv "$id" >/dev/null || failed=1
  done <<< "$containers"

  networks=$network_id
  if discovered=$(docker network ls -q --no-trunc --filter "label=$label"); then
    networks=$(printf '%s\n%s\n' "$networks" "$discovered" | sort -u)
  else
    failed=1
  fi
  while IFS= read -r id; do
    [[ -n "$id" ]] || continue
    owner=$(docker network inspect --format "{{ index .Labels \"$label_key\" }}" "$id")
    if [[ "$owner" != "$run_id" ]]; then
      echo "Refusing cleanup of network with unexpected owner: $id" >&2
      failed=1
      continue
    fi
    docker network rm "$id" >/dev/null || failed=1
  done <<< "$networks"
  rm -rf -- "$work_dir" || failed=1
  if [[ $status -eq 0 && $failed -ne 0 ]]; then status=1; fi
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

fail() { echo "Smoke check failed: $*" >&2; exit 1; }
running() {
  [[ $(docker inspect --format '{{.State.Running}}' "$1") == true ]] || fail "Container stopped: $1"
}

echo "Smoke run: $run_id"
network_id=$(docker network create --label "$label" "$run_id")
db_id=$(docker create --label "$label" --network "$network_id" --network-alias postgres \
  --tmpfs /var/lib/postgresql/data:rw,size=128m \
  -e POSTGRES_DB=template -e POSTGRES_USER=template -e POSTGRES_PASSWORD=template postgres:17)
docker start "$db_id" >/dev/null
deadline=$((SECONDS + 60))
until docker exec "$db_id" pg_isready -h 127.0.0.1 -U template -d template >/dev/null 2>&1; do
  running "$db_id"
  (( SECONDS < deadline )) || fail "PostgreSQL did not become ready within 60 seconds"
  sleep 1
done

app_id=$(docker create --label "$label" --network "$network_id" -p 127.0.0.1::8080 \
  -e SPRING_PROFILES_ACTIVE=prod -e DB_URL=jdbc:postgresql://postgres:5432/template \
  -e DB_USERNAME=template -e DB_PASSWORD=template "$image")
docker start "$app_id" >/dev/null
port=$(docker port "$app_id" 8080/tcp) || {
  running "$app_id"
  fail "Could not resolve the application port"
}
if [[ ! "$port" =~ ^127\.0\.0\.1:[0-9]+$ ]]; then
  running "$app_id"
  fail "Unexpected port mapping: $port"
fi
base_url="http://$port"

request() {
  local method=$1 path=$2 expected=$3 payload=${4-} status
  local args=(--silent --show-error --connect-timeout 2 --max-time 5
    --output "$work_dir/response.json" --write-out '%{http_code}' --request "$method")
  if [[ -n "$payload" ]]; then args+=(-H 'Content-Type: application/json' --data "$payload"); fi
  status=$(curl "${args[@]}" "$base_url$path") || fail "Request failed: $method $path"
  if [[ "$status" != "$expected" ]]; then
    cat "$work_dir/response.json" >&2
    fail "$method $path returned $status, expected $expected"
  fi
}

deadline=$((SECONDS + 180))
while true; do
  running "$app_id"
  if curl --silent --connect-timeout 2 --max-time 5 --fail \
    "$base_url/actuator/health" > "$work_dir/health.json"; then
    if python3 - "$work_dir/health.json" <<'PY'
import json
import sys

body = json.load(open(sys.argv[1]))
assert isinstance(body, dict) and isinstance(body.get("status"), str), body
sys.exit(0 if body["status"] == "UP" else 2)
PY
    then break
    else
      result=$?
      [[ $result -eq 2 ]] || fail "Invalid health JSON response"
    fi
  fi
  (( SECONDS < deadline )) || fail "Application health did not become UP within 180 seconds"
  sleep 1
done

uid=$(docker exec "$app_id" id -u)
[[ "$uid" =~ ^[0-9]+$ && "$uid" != 0 ]] || fail "Application must run as a non-root user"
request GET /v3/api-docs 404
request GET /swagger-ui/index.html 404

# Validate the envelope and capture only the fixture that this run created.
entity_id() {
  python3 - "$work_dir/response.json" "$1" <<'PY'
import json
import sys

body = json.load(open(sys.argv[1]))
assert body["success"] is True and body["error"] is None, body
data = body["data"]
assert data["status"] == sys.argv[2], body
assert type(data["id"]) is int and data["id"] > 0, body
print(data["id"])
PY
}
request POST /api/v1/members 201 '{"name":"Smoke","email":"smoke@example.com"}'
member_id=$(entity_id ACTIVE)
request POST /api/v1/orders 201 "{\"memberId\":$member_id,\"productName\":\"Smoke\",\"amount\":100}"
order_id=$(entity_id PLACED)
request POST "/api/v1/members/$member_id/deactivate" 200
python3 - "$work_dir/response.json" <<'PY'
import json
import sys

body = json.load(open(sys.argv[1]))
assert body == {"success": True, "data": None, "error": None}, body
PY

deadline=$((SECONDS + 30))
while true; do
  running "$app_id"
  request GET "/api/v1/orders?memberId=$member_id&page=0&size=20" 200
  if python3 - "$work_dir/response.json" "$order_id" "$member_id" <<'PY'
import json
import sys

body = json.load(open(sys.argv[1]))
assert body["success"] is True and body["error"] is None, body
page = body["data"]
assert page["totalElements"] == 1 and len(page["content"]) == 1, body
order = page["content"][0]
assert order["id"] == int(sys.argv[2]) and order["memberId"] == int(sys.argv[3]), body
assert order["status"] in ("PLACED", "CANCELLED"), body
sys.exit(0 if order["status"] == "CANCELLED" else 2)
PY
  then break
  else
    result=$?
    [[ $result -eq 2 ]] || fail "Invalid order response while waiting for cancellation"
  fi
  (( SECONDS < deadline )) || fail "Order did not become CANCELLED within 30 seconds"
  sleep 1
done
echo "Container smoke passed: health, non-root, production docs, member/order/event flow"
