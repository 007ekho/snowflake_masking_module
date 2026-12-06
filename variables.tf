# ---------------------------------------------------------------------------
# Location
# ---------------------------------------------------------------------------
variable "database" {
  description = "Database that holds the masking policies."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", var.database))
    error_message = "database must be a plain Snowflake identifier (letters, digits, _ and $; no |, . or \")."
  }
}

variable "schema" {
  description = "Schema that holds the masking policies."
  type        = string
  default     = "TAGS"

  validation {
    condition     = can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", var.schema))
    error_message = "schema must be a plain Snowflake identifier (letters, digits, _ and $; no |, . or \")."
  }
}

# ---------------------------------------------------------------------------
# Policies
# ---------------------------------------------------------------------------
variable "policies" {
  description = <<-EOT
    Policy name => settings. The module holds no masking rules: the caller
    writes each body.
      data_type             - type the policy protects (VARCHAR, NUMBER, DATE, ...)
      body                  - SQL body. Refer to the masked value by argument_name.
      argument_name         - name of the masked value in the body. Default VAL.
      extra_arguments       - more columns for conditional masking, e.g.
                              [{ name = "CONSENT", type = "BOOLEAN" }]
      exempt_other_policies - default false
      comment               - free text
  EOT
  type = map(object({
    data_type     = string
    body          = string
    argument_name = optional(string, "VAL")
    extra_arguments = optional(list(object({
      name = string
      type = string
    })), [])
    exempt_other_policies = optional(bool, false)
    comment               = optional(string)
  }))

  validation {
    condition     = alltrue([for k in keys(var.policies) : can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", k))])
    error_message = "Policy names must be plain Snowflake identifiers."
  }

  validation {
    condition     = alltrue([for p in values(var.policies) : can(regex("^[A-Za-z_][A-Za-z0-9_(), ]*$", p.data_type))])
    error_message = "data_type must be a Snowflake type name, e.g. VARCHAR, NUMBER(38,0), TIMESTAMP_NTZ."
  }

  validation {
    condition     = alltrue([for p in values(var.policies) : length(trimspace(p.body)) > 0])
    error_message = "body must not be empty."
  }

  validation {
    condition = alltrue(flatten([
      for p in values(var.policies) : [
        for n in concat([p.argument_name], [for a in p.extra_arguments : a.name]) :
        can(regex("^[A-Za-z_][A-Za-z0-9_$]*$", n))
      ]
    ]))
    error_message = "argument_name and extra_arguments names must be plain identifiers."
  }

  validation {
    condition = alltrue([
      for p in values(var.policies) :
      length(distinct([for n in concat([p.argument_name], [for a in p.extra_arguments : a.name]) : upper(n)])) ==
      1 + length(p.extra_arguments)
    ])
    error_message = "Argument names must be unique within a policy."
  }

  # Cheap sanity check: a body that never mentions the masked value is
  # almost certainly a copy-paste mistake.
  validation {
    condition = alltrue([
      for p in values(var.policies) : strcontains(upper(p.body), upper(p.argument_name))
    ])
    error_message = "body never refers to argument_name (default VAL)."
  }
}