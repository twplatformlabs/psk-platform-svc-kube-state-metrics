#!/usr/bin/env bash
set -euo pipefail
source bash-functions.sh

# the argocd core reconciliation loop runs every 3min
sleep 240

cluster=$1
cluster_role=$2
argocd_namespace=$(jq -er .argocd_namespace environments/$cluster_role.json)
kube_state_metrics_chart_version=$(jq -er .kube_state_metrics_chart_version environments/$cluster_role.json)

# confirm new version has been synced
validate_argocore_helm_app_resource "$argocd_namespace" "kube-state-metrics" "$kube_state_metrics_chart_version"

# run basic smoketest for service health
bats test/kube-state-metrics-service-checks.bats
