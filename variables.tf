##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

variable "release_name" {
  description = "Stable release name scoped to this Terraform state."
  type        = string
  validation {
    condition     = length(trimspace(var.release_name)) > 0
    error_message = "release_name must not be empty."
  }
}

variable "artifact" {
  description = "Prepared deployment inputs. Paths are absolute, and image references use a sha256 digest. Set destroy only for a destroy plan."
  type = object({
    image        = optional(string)
    package_path = optional(string)
    static_dir   = optional(string)
    openapi_path = optional(string)
    version      = optional(string)
    destroy      = optional(bool, false)
  })
  default = {}
}

variable "settings" {
  description = "(Optional) Legacy API contract on a pre-provisioned API Management service. Default: null. Use either settings or both azure_configuration and apim_definition."
  type = object({
    resource_group        = string
    api_management_name   = string
    path                  = string
    display_name          = optional(string)
    revision              = optional(string, "1")
    subscription_required = optional(bool, true)
    service_url           = optional(string)
    policy_xml            = optional(string)
    required_product_ids  = optional(set(string), [])
    content_format        = optional(string, "openapi+json")
  })
  default = null
  validation {
    condition = var.settings == null ? (
      var.azure_configuration != null && var.apim_definition != null
      ) : (
      var.azure_configuration == null && var.apim_definition == null
    )
    error_message = "Provide either legacy settings or both azure_configuration and apim_definition; do not mix input modes."
  }
  validation {
    condition     = var.settings == null ? true : contains(["openapi", "openapi+json", "swagger-json"], var.settings.content_format)
    error_message = "Only inline OpenAPI YAML, OpenAPI JSON, and Swagger JSON are supported."
  }
  validation {
    condition     = try(var.settings.service_url, null) == null ? true : startswith(var.settings.service_url, "https://")
    error_message = "service_url must use HTTPS."
  }
  validation {
    condition     = var.settings == null ? true : var.settings.revision == "1"
    error_message = "This module owns an API's primary revision. Promotion and management of additional revisions are not supported."
  }
}

# azure_configuration: # (Required with apim_definition) Existing service and defaults for its application APIs.
#   resource_group: "deploy-rg" # (Required) APIM resource group.
#   api_management_name: "example-apim" # (Required) Existing APIM service.
#   service_url: "https://shared.example.com" # (Optional) Default HTTPS backend. Default: null.
#   subscription_required: true # (Optional) Default subscription requirement. Default: true if not set in either input.
#   required_product_ids: [] # (Optional) Product IDs to check read-only. Default: [] if not set in either input.
#   policy_xml: null # (Optional) Default XML applied to each API individually, not to the service. Default: null.
variable "azure_configuration" {
  description = "(Optional) Existing APIM service and shared API defaults. Default: null. Required when apim_definition is set."
  type = object({
    resource_group        = string
    api_management_name   = string
    service_url           = optional(string)
    subscription_required = optional(bool)
    required_product_ids  = optional(set(string))
    policy_xml            = optional(string)
  })
  default = null
  validation {
    condition = var.azure_configuration == null ? true : (
      can(regex("^[A-Za-z0-9_.()-]{1,90}$", var.azure_configuration.resource_group)) &&
      can(regex("^[A-Za-z][A-Za-z0-9-]{0,48}[A-Za-z0-9]$", var.azure_configuration.api_management_name))
    )
    error_message = "azure_configuration must identify an existing APIM service and resource group."
  }
  validation {
    condition     = try(var.azure_configuration.service_url, null) == null ? true : startswith(var.azure_configuration.service_url, "https://")
    error_message = "azure_configuration.service_url must use HTTPS."
  }
}

# apim_definition: # (Required with azure_configuration) One application API entry.
#   name: "orders" # (Required) Lowercase API catalog name.
#   version: "v1" # (Required) Lowercase API catalog version, not an APIM revision.
#   file_name: "orders" # (Required) Spec stem; artifact.openapi_path is the actual file used by this module.
#   api_name: "orders-existing" # (Optional) Stable APIM API name. Default: release_name.
#   path: "orders/v1" # (Optional) API route. Default: name/version.
#   display_name: "Orders API v1" # (Optional) APIM display name. Default: resolved API name.
#   revision: "1" # (Optional) Primary revision only. Default: "1".
#   content_format: "openapi+json" # (Optional) openapi, openapi+json, or swagger-json. Default: openapi+json.
#   service_url: "https://orders.example.com" # (Optional) HTTPS backend override. Default: inherit.
#   subscription_required: false # (Optional) Subscription requirement override. Default: inherit.
#   required_product_ids: [] # (Optional) Replace inherited read-only product IDs, or use [] to check none. Default: inherit.
#   policy_xml: null # (Optional) Replace inherited XML for this API only. Default: inherit.
variable "apim_definition" {
  description = "(Optional) One application API definition, with nullable inherited fields. Default: null. Required when azure_configuration is set."
  type = object({
    name                  = string
    version               = string
    file_name             = string
    api_name              = optional(string)
    path                  = optional(string)
    display_name          = optional(string)
    revision              = optional(string)
    content_format        = optional(string)
    service_url           = optional(string)
    subscription_required = optional(bool)
    required_product_ids  = optional(set(string))
    policy_xml            = optional(string)
  })
  default = null
  validation {
    condition = var.apim_definition == null ? true : alltrue([
      for key in [var.apim_definition.name, var.apim_definition.version] :
      try(can(regex("^[a-z0-9][a-z0-9_.-]{0,62}$", key)) && !strcontains(key, ".."), false)
    ])
    error_message = "apim_definition name and version must be lowercase path-safe strings."
  }
  validation {
    condition     = var.apim_definition == null ? true : can(regex("^[A-Za-z0-9_][A-Za-z0-9_.-]*(/[A-Za-z0-9_][A-Za-z0-9_.-]*)*$", var.apim_definition.file_name))
    error_message = "apim_definition.file_name must be a relative OpenAPI spec stem."
  }
  validation {
    condition = try(var.apim_definition.api_name, null) == null ? true : (
      can(regex("^[a-z0-9][a-z0-9_.-]{0,79}$", var.apim_definition.api_name)) &&
      !strcontains(var.apim_definition.api_name, "..")
    )
    error_message = "apim_definition.api_name must be a lowercase APIM identifier."
  }
  validation {
    condition     = try(var.apim_definition.service_url, null) == null ? true : startswith(var.apim_definition.service_url, "https://")
    error_message = "apim_definition.service_url must use HTTPS."
  }
  validation {
    condition     = try(var.apim_definition.revision, null) == null ? true : var.apim_definition.revision == "1"
    error_message = "This module owns an API's primary revision. Promotion and management of additional revisions are not supported."
  }
  validation {
    condition     = try(var.apim_definition.content_format, null) == null ? true : contains(["openapi", "openapi+json", "swagger-json"], var.apim_definition.content_format)
    error_message = "Only inline OpenAPI YAML, OpenAPI JSON, and Swagger JSON are supported."
  }
}
