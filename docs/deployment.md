# Azure API Management API Deployment

## Blueprint deployment

Opt in with `apis.enabled: true` and configure the API publishing overlay under `.cloudopsworks/vars/apigw/apis-<environment>.yaml`. This is not a primary application deployment target.

Pin the repository root, for example `git::https://github.com/cloudopsworks/terraform-module-azurerm-api-management-apis-deploy.git?ref=<approved-release>`. Use the existing target directory, backend key, release identity, and provider configuration when switching from the earlier application-deploy repository. This source move does not add a Terraform module nesting level or rename existing resources.

The caller must stage absolute application artifact paths, configure the backend and providers, and give the deployment identity only the needed permissions. Do not commit credentials or sensitive settings.

## Prerequisites and ownership

Supply a complete local OpenAPI 3 JSON (`openapi+json`) or YAML (`openapi`) or Swagger JSON (`swagger-json`) artifact. The module manages only the API's primary revision (`1`) and optional API-level policy XML on an existing APIM service. Import an existing API or API policy into its exact address if adopting an existing deployment. A separate platform Terragrunt project owns the APIM service, global policies, shared products, and product assignments. Additional revision promotion and operation-level policies are outside this module. Use an HTTPS backend (`service_url`).

Optional `required_product_ids` lists product IDs, not display names. Publishing checks that each listed product exists on the specified APIM service; a missing or unreadable product fails the plan. The publishing identity therefore needs APIM product read permission if this list is populated. This check does not create products or assign the API to them, and it is skipped during destroy.

**Handoff from earlier review builds:** Remove `product_ids` from app inputs. If the old app state tracked `azurerm_api_management_product_api.this` instances, back up the state and use a **normal upgrade plan** first. Review that the plan forgets those addresses without deleting their live links, then apply the upgrade before attempting a destroy. Do not use a destroy plan for the handoff: both engines can plan to delete a legacy link that is still in the app state. After the app state relinquishes the addresses, import the existing links into the separate platform state if that project should manage them. Do not manage an assignment from both states. This module requires Terraform or OpenTofu 1.10 or newer. Deleting the published API itself can remove its associations in Azure.

## Standalone Terragrunt

Blueprint consumers should not scaffold a second deployment. To generate a separate Terragrunt unit in an existing platform hierarchy, run:

```sh
terragrunt scaffold 'github.com/cloudopsworks/terraform-module-azurerm-api-management-apis-deploy?ref=<approved-release>'
```
