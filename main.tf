resource "snowflake_masking_policy" "this" {
  for_each = local.policies

  database = var.database
  schema   = var.schema
  name     = each.value.name

  dynamic "argument" {
    for_each = each.value.arguments
    content {
      name = argument.value.name
      type = argument.value.type
    }
  }

  return_data_type      = each.value.data_type
  body                  = each.value.body
  exempt_other_policies = each.value.exempt_other_policies
  comment               = each.value.comment

  lifecycle {
    # Changing data_type or arguments replaces the policy. Snowflake refuses
    # to drop a policy still bound to a tag or column.
    prevent_destroy = false
  }
}