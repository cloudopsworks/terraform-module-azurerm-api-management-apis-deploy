##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

mock_provider "azurerm" {}

run "apim_import" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group       = "deploy-rg"
      api_management_name  = "example-apim"
      path                 = "example"
      policy_xml           = "<policies><inbound><base /></inbound><backend><base /></backend><outbound><base /></outbound><on-error><base /></on-error></policies>"
      required_product_ids = ["internal", "partners"]
    }
    artifact = { openapi_path = abspath("tests/fixtures/openapi.json") }
  }

  assert {
    condition     = azurerm_api_management_api.this.import[0].content_value == file("tests/fixtures/openapi.json")
    error_message = "APIM must consume the packaged OpenAPI locally."
  }

  assert {
    condition = (
      azurerm_api_management_api.this.api_management_name == "example-apim" &&
      azurerm_api_management_api.this.resource_group_name == "deploy-rg" &&
      azurerm_api_management_api_policy.this[0].api_name == azurerm_api_management_api.this.name &&
      azurerm_api_management_api_policy.this[0].xml_content == var.settings.policy_xml
    )
    error_message = "The module must bind the policy to this API on the specified existing APIM service."
  }

  assert {
    condition = (
      toset(keys(data.azurerm_api_management_product.required)) == toset(["internal", "partners"]) &&
      alltrue([for id, product in data.azurerm_api_management_product.required :
        product.product_id == id &&
        product.api_management_name == "example-apim" &&
        product.resource_group_name == "deploy-rg"
      ])
    )
    error_message = "Prerequisite product IDs must be checked read-only on the same APIM service as the API."
  }
}

run "apim_without_policy" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group      = "deploy-rg"
      api_management_name = "example-apim"
      path                = "example"
    }
    artifact = { openapi_path = abspath("tests/fixtures/openapi.json") }
  }

  assert {
    condition = (
      length(azurerm_api_management_api_policy.this) == 0 &&
      length(data.azurerm_api_management_product.required) == 0
    )
    error_message = "With no API policy or required product IDs configured, a plain API publication must not add either."
  }
}

run "apim_missing_spec" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group      = "deploy-rg"
      api_management_name = "example-apim"
      path                = "example"
      policy_xml          = "<policies><inbound><base /></inbound><backend><base /></backend><outbound><base /></outbound><on-error><base /></on-error></policies>"
    }
  }

  expect_failures = [azurerm_api_management_api.this]
}
