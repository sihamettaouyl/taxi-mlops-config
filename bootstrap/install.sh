#!/usr/bin/env bash
# Bootstrap : les SEULES commandes kubectl "manuelles" du projet (installer l'agent GitOps).
# Après ce script, tout changement passe par Git.
set -euo pipefail

ARGOCD_VERSION="v3.6.1"
cd "$(dirname "$0")/.."

if grep -rq "sihamettaouyl" argocd apps bootstrap/root-app.yaml; then
  echo "Remplace d'abord sihamettaouyl (voir README)"; exit 1
fi

kind create cluster --config bootstrap/kind-config.yaml

kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts \
  -f "https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml"
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=300s

# Économie de mémoire (PC à 8 Go) : composants d'Argo CD inutiles ici.
# (applicationset-controller : à remettre à 1 réplique pour le stretch goal "preview par PR")
kubectl -n argocd scale deploy argocd-dex-server argocd-applicationset-controller --replicas=0

# Secret du webhook de notification (jamais dans Git).
if [[ -n "${DISCORD_WEBHOOK_URL:-}" ]]; then
  kubectl -n argocd create secret generic argocd-notifications-secret \
    --from-literal=discord-webhook-url="${DISCORD_WEBHOOK_URL}" \
    --dry-run=client -o yaml | kubectl apply -f -
fi

# App-of-apps : à partir d'ici, Argo CD tire tout depuis Git.
kubectl apply -f bootstrap/root-app.yaml

echo
echo "Mot de passe admin Argo CD :"
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
echo "UI : kubectl -n argocd port-forward svc/argocd-server 8443:443  ->  https://localhost:8443"
