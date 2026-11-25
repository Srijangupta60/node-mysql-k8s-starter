resource "kubernetes_manifest" "shared_qe_prod_gateway" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "Gateway"

    metadata = {
      name      = "shared-qe-prod-gateway"
      namespace = "azure-alb-system"

      annotations = {
        "alb.networking.azure.io/alb-namespace" = "azure-alb-system"
        "alb.networking.azure.io/alb-name"      = "shared-qe-prod-alb"
      }
    }

    spec = {
      gatewayClassName = "azure-alb-external"

      listeners = [
        {
          name     = "http"
          port     = 80
          protocol = "HTTP"

          allowedRoutes = {
            namespaces = {
              from = "All"
            }
          }
        }
      ]
    }
  }

  depends_on = [
    kubernetes_manifest.application_load_balancer
  ]
}