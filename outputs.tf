##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

output "id" {
  description = "ARM resource ID of the deployed API revision."
  value       = azurerm_api_management_api.this.id
}
