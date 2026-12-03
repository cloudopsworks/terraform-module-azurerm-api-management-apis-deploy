locals {
  local_vars = yamldecode(file("inputs.yaml"))
}

include "root" {
  path = find_in_parent_folders("{{ .RootFileName }}")
}

terraform {
  source = "{{ .sourceUrl }}"
}

inputs = {
  release_name        = local.local_vars.release_name
  azure_configuration = try(local.local_vars.azure_configuration, null)
  apim_definition     = try(local.local_vars.apim_definition, null)
  settings            = try(local.local_vars.settings, null)
  artifact            = try(local.local_vars.artifact, {})
}
