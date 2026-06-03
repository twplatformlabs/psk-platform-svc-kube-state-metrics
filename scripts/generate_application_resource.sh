#!/usr/bin/env bash
set -euo pipefail
source bash-functions.sh

cluster_role=$1

kube_state_metrics_chart_version=$(jq -er .kube_state_metrics_chart_version environments/$cluster_role.json)
argocd_namespace=$(jq -er .argocd_namespace environments/$cluster_role.json)

# perform trivy scan of chart with role configuration.
# ArgoCD Core will do the actual Helm install, this is just a pre-flight security review
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
trivyScan "prometheus-community/kube-state-metrics" "kube-state-metrics" \
          "$kube_state_metrics_chart_version" \
          "deploy-templates/default-values.yaml"

mkdir deploy-files

# update the application.yaml with the new chart version then stage the files for writing to the app-of-app config repo
cat <<EOF > deploy-files/application.yaml
# roles/.../kube-state-metrics/application.yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: kube-state-metrics
  namespace: $argocd_namespace
  finalizers:
    - resources-finalizer.argocd.argoproj.io
  annotations:
    argocd.argoproj.io/sync-wave: "1"
spec:
  project: psk-aws-control-plane-configuration

  sources:
    - repoURL: https://prometheus-community.github.io/helm-charts/
      chart: kube-state-metrics
      targetRevision: $kube_state_metrics_chart_version
      helm:
        valueFiles:
          - \$config/roles/$cluster_role/kube-state-metrics/default-values.yaml
          - \$config/roles/$cluster_role/kube-state-metrics/$cluster_role-values.yaml
    - repoURL: https://github.com/twplatformlabs/psk-aws-control-plane-configuration
      targetRevision: HEAD
      ref: config
  destination:
    server: https://kubernetes.default.svc
    namespace: kube-system
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    retry:
      limit: 5
      backoff:
        duration: 30s
        factor: 2
        maxDuration: 5m
EOF

cp deploy-templates/default-values.yaml deploy-files/default-values.yaml
cp deploy-templates/$cluster_role-values.yaml deploy-files/$cluster_role-values.yaml
