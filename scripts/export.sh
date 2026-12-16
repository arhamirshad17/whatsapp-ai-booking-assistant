#!/bin/bash
# Export TEST workflows from n8n into the repo (pretty JSON for GitHub),
# then build the PROD copies with scripts/promote.py.
set -e
cd "$(dirname "$0")/.."
export_wf () {
  docker exec n8n-n8n-1 n8n export:workflow --id="$1" --pretty --output="/tmp/$2"
  docker cp "n8n-n8n-1:/tmp/$2" "workflows/test/$2"
}
export_wf BO1xANNgBTriN7Ih 01-inbound-router.json
export_wf JWhYWurxFOM2V37k 03-booking-tools.json
export_wf DN5cr3VWhKEbUnGS 04-reminders.json
export_wf yfrtKmrSwgzFItPb 05-handoff.json
export_wf JhP75iZNjnLSzofy 05-release-handoff.json
export_wf ysqfya0cOBXkKRXK 99-error-alerts.json
echo "Exported to workflows/test/"
python3 scripts/promote.py
