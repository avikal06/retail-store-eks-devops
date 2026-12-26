#!/bin/bash
# ADDED (not in the course): writes YOUR Amazon Managed Prometheus workspace ID
# into the metrics collector manifest. Run once, after `terraform apply` in
# terraform/04_opentelemetry.
set -euo pipefail
cd "$(dirname "$0")"
WS=$(terraform -chdir=../terraform/04_opentelemetry output -raw amp_workspace_id)
sed -i '' "s|__AMP_WORKSPACE_ID__|$WS|" 04_metrics_collector.yaml
grep -n "aps-workspaces" 04_metrics_collector.yaml
