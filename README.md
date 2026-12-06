# Snowflake Masking Policy Module

Creates Snowflake masking policies from a map, one per entry.
**Holds no masking rules**: the calling repo writes every body, so each
team decides who sees what.

## Inputs
| Name | Type | Default | Notes |
|---|---|---|---|
| `database` | string | (required) | Same database as the tags |
| `schema` | string | `TAGS` | Same schema as the tags, so the tag module finds policies by short name |
| `policies` | map(object) | (required) | See below |

Each policy:
| Field | Default | Meaning |
|---|---|---|
| `data_type` | (required) | Type the policy protects, e.g. `VARCHAR`, `DATE` |
| `body` | (required) | SQL body. Refer to the masked value as `VAL` (or `argument_name`) |
| `argument_name` | `VAL` | Name of the masked value inside the body |
| `extra_arguments` | `[]` | Extra columns for conditional masking |
| `exempt_other_policies` | `false` | |
| `comment` | `null` | |

## Usage
The rule lives in the calling repo:
```hcl
locals {
  unmask_condition = join("\n    OR ", flatten([
    for r in var.authorized_roles : [
      "IS_ROLE_IN_SESSION('${upper(r)}')",
      "ARRAY_CONTAINS('${upper(r)}'::VARIANT, PARSE_JSON(CURRENT_AVAILABLE_ROLES()))",
    ]
  ]))
}

module "masking_policies" {
  source   = "git::https://github.com/YOUR_ORGANIZATION/snowflake_masking_module.git?ref=v1.0.0"
  database = "GOVERNANCE_DATABASE"
  schema   = "POLICY_SCHEMA"

  policies = {
    MASK_PERSONAL_DATA = {
      data_type = "VARCHAR"
      body      = <<-SQL
        CASE
          WHEN ${local.unmask_condition} THEN VAL
          ELSE REGEXP_REPLACE(VAL, '^[^@]+', '****')
        END
      SQL
    }
  }
}
```

## Conditional masking
```hcl
MASK_PERSONAL_DATA_CONSENT = {
  data_type       = "VARCHAR"
  extra_arguments = [{ name = "CONSENT", type = "BOOLEAN" }]
  body            = "CASE WHEN CONSENT THEN VAL ELSE '***MASKED***' END"
}
```
Snowflake does not allow policies with extra arguments on tags; attach
those to columns directly.

## Outputs
`fully_qualified_names`, `names`, `bodies` (maps keyed by policy name).

## Validation
- Names and argument names are plain identifiers; argument names unique.
- `body` is not empty and mentions the masked value.

## Does not
- Decide who sees what (the caller's body does).
- Bind policies to tags or columns (the tag module does that).
- Manage tables, ever.

## Privileges
`CREATE MASKING POLICY` on the schema.

## Safety
- Changing a body changes what everyone sees, immediately. Review like an access change.
- Changing `data_type` or arguments replaces the policy and is blocked by
  `prevent_destroy`. Snowflake also refuses to drop a policy that is still bound.