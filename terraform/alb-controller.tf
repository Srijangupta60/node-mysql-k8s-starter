
resource "helm_release" "alb_controller" {
  name       = "alb-controller"
  repository = "oci://mcr.microsoft.com/application-lb/charts"
  chart      = "alb-controller"
  version    = "1.13.0"

  namespace        = "azure-alb-system"
  create_namespace = true

  values = [
    yamlencode({
      albController = {
        namespace = "azure-alb-system"

        podIdentity = {
          clientID = azurerm_user_assigned_identity.alb_controller.client_id
        }
      }
    })
  ]

  depends_on = [
    azurerm_federated_identity_credential.alb_controller,
    azurerm_role_assignment.alb_controller_reader,
    azurerm_role_assignment.alb_controller_config_manager,
    azurerm_role_assignment.alb_controller_network
  ]
}
