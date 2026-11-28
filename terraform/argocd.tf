# --------------------------------------------------
# Argo CD
# --------------------------------------------------

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = "10.20.0"

  namespace        = "argocd"
  create_namespace = true

  wait    = true
  timeout = 600
  atomic  = true

  set {
    name  = "server.service.type"
    value = "ClusterIP"
  }
}
