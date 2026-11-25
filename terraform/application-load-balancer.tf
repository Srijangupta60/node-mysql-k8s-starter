
resource "kubernetes_manifest" "application_load_balancer" {
  manifest = {
    apiVersion = "alb.networking.azure.io/v1"
    kind       = "ApplicationLoadBalancer"

    metadata = {
      name      = "shared-qe-prod-alb"
      namespace = "azure-alb-system"
    }

    spec = {
      associations = [
        azurerm_subnet.alb.id
      ]
    }
  }

  depends_on = [
    helm_release.alb_controller
  ]
}
