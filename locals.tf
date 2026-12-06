locals {
  # Shape only, no rules: names upper-cased, bodies trimmed, the masked
  # value first in the argument list (Snowflake requires that).
  policies = {
    for name, p in var.policies : name => {
      name      = upper(name)
      data_type = upper(p.data_type)
      body      = trimspace(p.body)
      arguments = concat(
        [{ name = upper(p.argument_name), type = upper(p.data_type) }],
        [for a in p.extra_arguments : { name = upper(a.name), type = upper(a.type) }],
      )
      exempt_other_policies = p.exempt_other_policies
      comment               = p.comment
    }
  }
}