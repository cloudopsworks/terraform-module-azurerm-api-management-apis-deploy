##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

locals {
  openapi = var.artifact.destroy ? null : try(file(var.artifact.openapi_path), null)
}

data "azurerm_api_management_product" "required" {
  for_each = var.artifact.destroy ? toset([]) : var.settings.required_product_ids

  product_id          = each.value
  api_management_name = var.settings.api_management_name
  resource_group_name = var.settings.resource_group
}

resource "azurerm_api_management_api" "this" {
  name                  = var.release_name
  resource_group_name   = var.settings.resource_group
  api_management_name   = var.settings.api_management_name
  revision              = var.settings.revision
  display_name          = coalesce(var.settings.display_name, var.release_name)
  path                  = var.settings.path
  protocols             = ["https"]
  service_url           = var.settings.service_url
  subscription_required = var.settings.subscription_required

  depends_on = [data.azurerm_api_management_product.required]

  dynamic "import" {
    for_each = local.openapi == null ? [] : [local.openapi]
    content {
      content_format = var.settings.content_format
      content_value  = import.value
    }
  }

  lifecycle {
    precondition {
      condition     = !var.artifact.destroy
      error_message = "artifact.destroy is only valid for a Terraform destroy plan, not for normal changes."
    }
    precondition {
      condition     = local.openapi != null
      error_message = "A readable, local OpenAPI artifact is required for deployment."
    }
  }
}

resource "azurerm_api_management_api_policy" "this" {
  count = var.settings.policy_xml == null ? 0 : 1

  api_name            = azurerm_api_management_api.this.name
  api_management_name = azurerm_api_management_api.this.api_management_name
  resource_group_name = azurerm_api_management_api.this.resource_group_name
  xml_content         = var.settings.policy_xml
}

# Detach assignments from earlier review builds without deleting them in APIM.
# The platform Terragrunt project owns any product membership it adopts.
removed {
  from = azurerm_api_management_product_api.this

  lifecycle {
    destroy = false
  }
}
