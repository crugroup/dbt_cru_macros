# dbt_cru_macros

A general-purpose dbt macro package by CRU. Most macros target Snowflake. Generic tests dispatch on the
adapter, so they also run on ClickHouse and other engines.

## Generic tests

| Test | Engines | Purpose |
|---|---|---|
| `unique_combination_of_columns` | Snowflake, ClickHouse, any other (plain `group by`) | Same check and arguments as `dbt_utils.unique_combination_of_columns`, for large tables. Snowflake hashes the columns and rechecks only the repeated hashes. ClickHouse sorts the rows and compares neighbours (no hashing). |

```yaml
data_tests:
  - dbt_cru_macros.unique_combination_of_columns:
      arguments:
        combination_of_columns:
          - col_a
          - col_b
```

To move a model from `dbt_utils`, change only the prefix: `dbt_utils.unique_combination_of_columns` becomes
`dbt_cru_macros.unique_combination_of_columns`. The optional `quote_columns` argument works as in `dbt_utils`.

## Installation

Add the following to your project's `packages.yml`:

```yaml
packages:
  - tarball: https://github.com/crugroup/dbt_cru_macros/archive/refs/tags/v0.3.1.tar.gz
    name: 'dbt_cru_macros'
```

Then run:

```bash
dbt deps
```

---

## Development

### Prerequisites

- Python ≥ 3.11
- [pre-commit](https://pre-commit.com/)
- [SQLFluff](https://sqlfluff.com/) with Snowflake dialect
- [dbt-core](https://docs.getdbt.com/)

### Setup

```bash
pip install pre-commit sqlfluff dbt-core dbt-snowflake
pre-commit install
```

### Linting

```bash
sqlfluff lint macros/
sqlfluff fix macros/
pre-commit run --all-files
```

---

## Contributing

1. Fork the repository and create a feature branch.
2. Add or modify macros inside `macros/`.
3. Add/update the corresponding yml file to sync documentation.
4. Ensure all pre-commit hooks pass before opening a pull request.

---

## License

See [LICENSE](LICENSE) for details.
