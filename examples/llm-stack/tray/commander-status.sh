#!/usr/bin/env bash
# One-shot read-only status of the Commander local LLM stack, as key=value lines.
# Safe to poll every few seconds from commander-tray.ps1 (never mutates anything).
set -u

STACK_DIR=$(cd "$(dirname "$0")/.." && pwd)
COMPOSE="$STACK_DIR/docker-compose.yml"
ENDPOINT="${COMMANDER_LLM_ENDPOINT:-http://127.0.0.1:9292}"

container_name="commander-llama-swap"
if [ -f "$COMPOSE" ]; then
    parsed=$(awk '/container_name:/ {print $2; exit}' "$COMPOSE" 2>/dev/null)
    [ -n "$parsed" ] && container_name="$parsed"
fi
echo "container_name=$container_name"

state=$(docker inspect -f '{{.State.Status}}' "$container_name" 2>/dev/null) || state="absent"
echo "container=$state"

health=$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}' "$container_name" 2>/dev/null) || health="-"
echo "health=$health"

loaded_model=""
models_count=0
if [ "$state" = "running" ]; then
    running_json=$(curl -sf --max-time 1 "$ENDPOINT/running" 2>/dev/null || true)
    if [ -n "$running_json" ]; then
        # Extract first model name from {"running":[{"model":"..."}]} without requiring jq.
        loaded_model=$(printf '%s' "$running_json" | sed -n 's/.*"model"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
    fi
    models_json=$(curl -sf --max-time 1 "$ENDPOINT/v1/models" 2>/dev/null || true)
    if [ -n "$models_json" ]; then
        models_count=$(printf '%s' "$models_json" | grep -o '"id"[[:space:]]*:' | wc -l | tr -d ' ')
    fi
fi
echo "loaded_model=${loaded_model:-none}"
echo "models_count=$models_count"

if command -v nvidia-smi >/dev/null 2>&1; then
    nvidia-smi --query-gpu=memory.used,memory.total,utilization.gpu,temperature.gpu \
        --format=csv,noheader,nounits 2>/dev/null | head -n 1 | \
        awk -F', *' '{
            print "gpu_used_mb=" $1
            print "gpu_total_mb=" $2
            print "gpu_util=" $3
            printf "gpu_temp=%.0f\n", $4
        }'
fi
