# Azure API Management API Deployment

## Blueprint deployment

Opt in with `apis.enabled: true` and configure the API publishing overlay under `.cloudopsworks/vars/apigw/apis-<environment>.yaml`. This is not a primary application deployment target.

Pin the repository root, for example `git::https://github.com/cloudopsworks/terraform-module-azurerm-api-management-apis-deploy.git?ref=<approved-release>`. Use the existing target directory, backend key, release identity, and provider configuration when switching from the earlier application-deploy repository. This source move does not add a Terraform module nesting level or rename existing resources.

The caller must stage absolute application artifact paths, configure the backend and providers, and give the deployment identity only the needed permissions. Do not commit credentials or sensitive settings.

## API defaults and overrides

In the Blueprint API environment overlay, set the existing service's `resource_group` and `api_management_name` under `azure`. Also under `azure`, optionally set `service_url`, `subscription_required`, `required_product_ids`, and `policy_xml` as defaults for every `azure_apim` entry. Blueprint passes these values as `azure_configuration` and passes the matching entry as `apim_definition`.

For those four fields, an omitted or null entry value inherits the environment default. An explicit value replaces it: `subscription_required: false` disables the subscription requirement for one API, and `required_product_ids: []` skips its product checks. An inherited or overridden policy is applied to a single API resource, not to APIM globally.

The catalog entry supplies `name`, `version`, and `file_name`. By default the route is `name/version` and the APIM API name is the supplied `release_name`. Set `path` or `api_name` on the entry to keep an existing route or API name. The module reads only `artifact.openapi_path` for the OpenAPI content; it never searches by `file_name`. This input mode keeps the same API and policy resource addresses. Existing integrations can keep the original `settings` object and must not mix it with `azure_configuration` or `apim_definition`.

## Prerequisites and ownership

Supply a complete local OpenAPI 3 JSON (`openapi+json`) or YAML (`openapi`) or Swagger JSON (`swagger-json`) artifact. The module manages only the API's primary revision (`1`) and optional API-level policy XML on an existing APIM service. Import an existing API or API policy into its exact address if adopting an existing deployment. A separate platform Terragrunt project owns the APIM service, global policies, shared products, and product assignments. Additional revision promotion and operation-level policies are outside this module. Use an HTTPS backend (`service_url`).

Optional `required_product_ids` lists product IDs, not display names. Publishing checks that each listed product exists on the specified APIM service; a missing or unreadable product fails the plan. The publishing identity therefore needs APIM product read permission if this list is populated. This check does not create products or assign the API to them, and it is skipped during destroy.

**Handoff from earlier review builds:** Remove `product_ids` from app inputs. If the old app state tracked `azurerm_api_management_product_api.this` instances, back up the state and use a **normal upgrade plan** first. Review that the plan forgets those addresses without deleting their live links, then apply the upgrade before attempting a destroy. Do not use a destroy plan for the handoff: both engines can plan to delete a legacy link that is still in the app state. After the app state relinquishes the addresses, import the existing links into the separate platform state if that project should manage them. Do not manage an assignment from both states. This module requires Terraform or OpenTofu 1.10 or newer. Deleting the published API itself can remove its associations in Azure.

## Standalone Terragrunt

Blueprint consumers should not scaffold a second deployment. To generate a separate Terragrunt unit in an existing platform hierarchy, run:

```sh
terragrunt scaffold 'github.com/cloudopsworks/terraform-module-azurerm-api-management-apis-deploy?ref=<approved-release>'
```
