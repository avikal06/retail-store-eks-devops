#!/bin/bash
# ADDED (not in the course): the course values files contain the instructor's
# RDS and Redis addresses. This script reads YOUR addresses from the data-plane
# Terraform outputs and writes them into the values files.
#
# Run it once, after `terraform apply` in terraform/05_dataplane.
set -euo pipefail
cd "$(dirname "$0")"

TF_DIR=../terraform/05_dataplane
CATALOG=$(terraform -chdir=$TF_DIR output -raw catalog_rds_endpoint)
ORDERS=$(terraform -chdir=$TF_DIR output -raw orders_rds_postgresql_endpoint)   # already includes :5432
REDIS=$(terraform -chdir=$TF_DIR output -raw checkout_redis_endpoint)

sed -i '' "s|__CATALOG_RDS_ENDPOINT__|$CATALOG|" values-catalog-v2.0.0.yaml
sed -i '' "s|__ORDERS_RDS_ENDPOINT__|$ORDERS|" values-orders-v2.0.0.yaml
sed -i '' "s|__CHECKOUT_REDIS_ENDPOINT__|$REDIS|" values-checkout.yaml

echo "catalog  -> $CATALOG"
echo "orders   -> $ORDERS"
echo "checkout -> $REDIS:6379"
if grep -n "__.*_ENDPOINT__" values-*.yaml; then echo "ERROR: placeholders left"; exit 1; fi
