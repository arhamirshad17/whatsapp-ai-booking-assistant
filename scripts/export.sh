#!/bin/bash
# Export TEST workflows from n8n into the repo, formatted for GitHub.
set -e
cd "$(dirname "$0")/.."
docker exec n8n-n8n-1 n8n export:workflow --id=BO1xANNgBTriN7Ih --pretty --output=/tmp/wf01.json
docker cp n8n-n8n-1:/tmp/wf01.json workflows/test/01-inbound-router.json
docker exec n8n-n8n-1 n8n export:workflow --id=JWhYWurxFOM2V37k --pretty --output=/tmp/wf03.json
docker cp n8n-n8n-1:/tmp/wf03.json workflows/test/03-booking-tools.json
echo "Exported to workflows/test/"
