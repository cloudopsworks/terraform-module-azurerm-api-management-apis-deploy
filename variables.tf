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
  description = "API contract on a pre-provisioned API Management service."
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
  validation {
    condition     = contains(["openapi", "openapi+json", "swagger-json"], var.settings.content_format)
    error_message = "Only inline OpenAPI YAML, OpenAPI JSON, and Swagger JSON are supported."
  }
  validation {
    condition     = var.settings.service_url == null ? true : startswith(var.settings.service_url, "https://")
    error_message = "service_url must use HTTPS."
  }
  validation {
    condition     = var.settings.revision == "1"
    error_message = "This module owns an API's primary revision. Promotion and management of additional revisions are not supported."
  }
}
