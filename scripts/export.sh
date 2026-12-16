#!/bin/bash
# Export TEST workflows from n8n into the repo, formatted for GitHub.
set -e
cd "$(dirname "$0")/.."
export_wf () {
  docker exec n8n-n8n-1 n8n export:workflow --id="$1" --pretty --output="/tmp/$2"
  docker cp "n8n-n8n-1:/tmp/$2" "workflows/test/$2"
}
export_wf BO1xANNgBTriN7Ih 01-inbound-router.json
export_wf JWhYWurxFOM2V37k 03-booking-tools.json
export_wf yfrtKmrSwgzFItPb 05-handoff.json
export_wf JhP75iZNjnLSzofy DN5cr3VWhKEbUnGS ysqfya0cOBXkKRXK 05-release-handoff.json
echo "Exported to workflows/test/"
