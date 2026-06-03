@test "kube-state-metrics status is Running" {
  run bash -c "kubectl get po -n kube-system -o wide | grep 'kube-state-metrics'"
  [[ "${output}" =~ "Running" ]]
}

@test "kube-state-metrics logs show service has started successfully" {
  run bash -c "kubectl logs deployment/kube-state-metrics -n kube-system -c kube-state-metrics"
  [[ "${output}" =~ "Started kube-state-metrics self metrics server" ]]
}

# if kube-state-metrics is functioning, should see metrics from karpenter, and argocd core since that is how it got deployed
@test "kube-state-metrics reporting metrics from previously deployed services" {
  run bash -c "kubectl get --raw /api/v1/namespaces/kube-system/services/kube-state-metrics:http/proxy/metrics"
  [[ "${output}" =~ "karpenter" ]]
  [[ "${output}" =~ "kube_service_spec_type\{namespace=\"psk-system\",service=\"argocd-repo-server\"" ]]
  [[ "${output}" =~ "kube_statefulset_created{namespace=\"psk-system\",statefulset=\"argocd-application-controller\"" ]]
}
