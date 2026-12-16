# taxi-mlops-config — dépôt de configuration (source de vérité GitOps)

Tout ce qui tourne dans le cluster est décrit ici. Aucun `kubectl apply` manuel après le bootstrap.

| Dossier | Rôle |
|---|---|
| `bootstrap/` | Seules commandes manuelles : Kind + Argo CD + application racine (app-of-apps) |
| `argocd/apps/` | Une Application Argo CD par composant (synchronisées par `root`) |
| `argocd/staged/` | `taxi-prod`, à déplacer dans `apps/` par commit **après** la publication de l'image et du modèle v1 |
| `argocd/optional/` | Stretch goals (preview par PR, blue-green), activés par `git mv` vers `apps/` |
| `platform/` | MLflow, configuration des notifications |
| `apps/taxi/analysis/` | Le gate de promotion (AnalysisTemplate, 4 requêtes Prometheus) |
| `apps/taxi/base/` | COMMENT on déploie : Rollout canary 10 → 30 → 100 %, Services, Ingress |
| `apps/taxi/release/` | CE QUI est déployé : tag d'image + URI du modèle. **Seul dossier modifié par la CI, via PR** |
| `apps/taxi/overlays/` | OÙ on déploie : `prod` (avec trafic labellisé), `preview` |
| `scripts/collect-evidence.sh` | Capture des preuves de chaque scénario |

Avant le premier push : remplacer `sihamettaouyl` (minuscules) dans `argocd/`, `apps/` et `bootstrap/root-app.yaml`.
Rollback permanent : `git revert` du commit de release. 
