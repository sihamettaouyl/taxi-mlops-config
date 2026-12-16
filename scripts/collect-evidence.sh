#!/usr/bin/env bash
# Capture l'état complet d'un scénario dans evidence/<nom>-<date>/ (à joindre au rapport).
# Usage (depuis taxi-mlops-config/) : scripts/collect-evidence.sh canary-success
set -euo pipefail
NAME="${1:?nom du scénario, ex. canary-success}"
NS="${NS:-taxi-prod}"
OUT="evidence/${NAME}-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"

git log --oneline -n 10 > "$OUT/git-log.txt"
kubectl -n argocd get application taxi-prod -o yaml > "$OUT/argocd-application.yaml"
kubectl -n argocd get application taxi-prod \
  -o jsonpath='{range .status.history[*]}{.deployedAt}{"\t"}{.revision}{"\n"}{end}' > "$OUT/argocd-history.txt"
kubectl -n "$NS" get rollout taxi -o yaml > "$OUT/rollout.yaml"
kubectl argo rollouts -n "$NS" get rollout taxi > "$OUT/rollout-status.txt" 2>&1 || true
kubectl -n "$NS" get analysisrun -o wide > "$OUT/analysisruns.txt" 2>&1 || true
kubectl -n "$NS" get analysisrun -o yaml > "$OUT/analysisruns.yaml"
for ar in $(kubectl -n "$NS" get analysisrun -o name); do
  echo "== $ar" >> "$OUT/analysis-values.txt"
  kubectl -n "$NS" get "$ar" -o jsonpath='{range .status.metricResults[*]}{.name}{"\t"}{.phase}{"\t"}{.measurements[*].value}{"\n"}{end}' >> "$OUT/analysis-values.txt"
done
kubectl -n "$NS" get events --sort-by=.lastTimestamp > "$OUT/events.txt"
kubectl -n "$NS" get ingress -o yaml > "$OUT/ingress.yaml"
kubectl -n "$NS" get rs,pods -o wide --show-labels > "$OUT/pods.txt"
kubectl -n "$NS" get pods -l app=taxi \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\tmodel="}{.metadata.annotations.model-version}{"\trun="}{.metadata.annotations.mlflow-run-id}{"\tapp-sha="}{.metadata.annotations.app-git-sha}{"\n"}{end}' > "$OUT/traceability.txt"
curl -s -H "Host: taxi.local" http://localhost:8080/info > "$OUT/info.json" || true

echo "Preuves enregistrées dans $OUT"
ls -1 "$OUT"
