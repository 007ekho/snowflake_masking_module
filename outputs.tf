output "fully_qualified_names" {
  description = "Policy key => quoted FQN, e.g. \"GOV_DB_DEV\".\"TAGS\".\"MASK_STRING\"."
  value       = { for k, p in snowflake_masking_policy.this : k => p.fully_qualified_name }
}

output "names" {
  description = "Policy key => name as stored in Snowflake."
  value       = { for k, p in snowflake_masking_policy.this : k => p.name }
}

output "bodies" {
  description = "Policy key => SQL body sent to Snowflake. Handy for review in plan output."
  value       = { for k, p in local.policies : k => p.body }
}