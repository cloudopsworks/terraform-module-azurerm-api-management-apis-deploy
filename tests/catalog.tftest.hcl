##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

mock_provider "azurerm" {}

variables {
  release_name = "example-orders-v1"
  artifact     = { openapi_path = abspath("tests/fixtures/openapi.json") }
  azure_configuration = {
    resource_group        = "deploy-rg"
    api_management_name   = "example-apim"
    service_url           = "https://shared.example.com"
    subscription_required = true
    required_product_ids  = ["internal"]
    policy_xml            = "<policies><inbound><base /></inbound></policies>"
  }
}

run "inherited_environment_defaults" {
  command = plan

  variables {
    apim_definition = {
      name                  = "orders"
      version               = "v1"
      file_name             = "orders"
      service_url           = null
      subscription_required = null
      required_product_ids  = null
      policy_xml            = null
    }
  }

  assert {
    condition = (
      azurerm_api_management_api.this.name == "example-orders-v1" &&
      azurerm_api_management_api.this.display_name == "example-orders-v1" &&
      azurerm_api_management_api.this.resource_group_name == "deploy-rg" &&
      azurerm_api_management_api.this.api_management_name == "example-apim" &&
      azurerm_api_management_api.this.path == "orders/v1" &&
      azurerm_api_management_api.this.revision == "1" &&
      azurerm_api_management_api.this.service_url == "https://shared.example.com" &&
      azurerm_api_management_api.this.subscription_required
    )
    error_message = "The API must inherit environment defaults and use the release name and name/version route when no overrides are given."
  }

  assert {
    condition = (
      toset(keys(data.azurerm_api_management_product.required)) == toset(["internal"]) &&
      azurerm_api_management_api_policy.this[0].api_name == azurerm_api_management_api.this.name &&
      azurerm_api_management_api_policy.this[0].xml_content == var.azure_configuration.policy_xml &&
      azurerm_api_management_api.this.import[0].content_value == file("tests/fixtures/openapi.json")
    )
    error_message = "Defaults must keep products read-only and the policy scoped to this API, while consuming only the caller-resolved artifact."
  }
}

run "per_api_overrides" {
  command = plan

  variables {
    apim_definition = {
      name                  = "orders"
      version               = "v1"
      file_name             = "orders"
      api_name              = "original-api"
      display_name          = "Orders V1"
      path                  = "existing/orders"
      service_url           = "https://orders.example.com"
      subscription_required = false
      required_product_ids  = []
      policy_xml            = "<policies><outbound><base /></outbound></policies>"
    }
  }

  assert {
    condition = (
      azurerm_api_management_api.this.name == "original-api" &&
      azurerm_api_management_api.this.display_name == "Orders V1" &&
      azurerm_api_management_api.this.path == "existing/orders" &&
      azurerm_api_management_api.this.service_url == "https://orders.example.com" &&
      !azurerm_api_management_api.this.subscription_required &&
      length(data.azurerm_api_management_product.required) == 0 &&
      azurerm_api_management_api_policy.this[0].api_name == "original-api" &&
      azurerm_api_management_api_policy.this[0].xml_content == var.apim_definition.policy_xml
    )
    error_message = "The API must keep identity overrides and replace defaults, including an explicit false or empty product set."
  }
}

run "mixed_modes_are_rejected" {
  command = plan

  variables {
    settings = {
      resource_group      = "legacy-rg"
      api_management_name = "legacy-apim"
      path                = "old"
    }
    apim_definition = {
      name      = "orders"
      version   = "v1"
      file_name = "orders"
    }
  }

  expect_failures = [var.settings]
}

run "partial_mode_is_rejected" {
  command = plan

  expect_failures = [var.settings]
}
