##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

locals {
  openapi = var.artifact.destroy ? null : try(file(var.artifact.openapi_path), null)
  # Nullable catalog fields inherit; explicit false and empty product sets are overrides.
  settings = merge(
    {
      api_name              = var.release_name
      resource_group        = null
      api_management_name   = null
      path                  = try("${var.apim_definition.name}/${var.apim_definition.version}", null)
      display_name          = null
      revision              = "1"
      content_format        = "openapi+json"
      service_url           = null
      subscription_required = true
      required_product_ids  = toset([])
      policy_xml            = null
    },
    { for key, value in merge({}, var.azure_configuration) : key => value if value != null },
    { for key, value in merge({}, var.apim_definition) : key => value if value != null },
    var.settings,
  )
}

data "azurerm_api_management_product" "required" {
  for_each = var.artifact.destroy ? toset([]) : local.settings.required_product_ids

  product_id          = each.value
  api_management_name = local.settings.api_management_name
  resource_group_name = local.settings.resource_group
}

resource "azurerm_api_management_api" "this" {
  name                  = local.settings.api_name
  resource_group_name   = local.settings.resource_group
  api_management_name   = local.settings.api_management_name
  revision              = local.settings.revision
  display_name          = coalesce(local.settings.display_name, local.settings.api_name)
  path                  = local.settings.path
  protocols             = ["https"]
  service_url           = local.settings.service_url
  subscription_required = local.settings.subscription_required

  depends_on = [data.azurerm_api_management_product.required]

  dynamic "import" {
    for_each = local.openapi == null ? [] : [local.openapi]
    content {
      content_format = local.settings.content_format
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
  count = local.settings.policy_xml == null ? 0 : 1

  api_name            = azurerm_api_management_api.this.name
  api_management_name = azurerm_api_management_api.this.api_management_name
  resource_group_name = azurerm_api_management_api.this.resource_group_name
  xml_content         = local.settings.policy_xml
}

# Detach assignments from earlier review builds without deleting them in APIM.
# The platform Terragrunt project owns any product membership it adopts.
removed {
  from = azurerm_api_management_product_api.this

  lifecycle {
    destroy = false
  }
}
