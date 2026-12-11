# Agent Guide

## Purpose and layout

This repository manages Globus Connect Server v5 guest collections. Read `README.md` for setup and user-facing behavior.

- `bin/create-collection.sh` creates a guest collection for a single project directory. It reads `project_name` from `project_metadata.yml` and tags the collection with the directory name.
- `bin/find_collections.sh` and `lib/find_collections.py` find collections by keyword, with pagination and timeout protections.
- `bin/delete-collection.sh` immediately deletes the collection specified by ID.
- `bin/add-collection-admin.sh` and `lib/add_collection_admin.py` resolve an identity and grant it a collection administrator role.
- `lib/common.sh` loads and validates configuration and authentication settings for the shell commands.
- `tests/local.sh`, `tests/mock-globus.sh`, and `tests/mock_modules/` provide offline coverage; `tests/smoke.sh` exercises a live endpoint.

## Safety boundaries

- Never run live create, delete, role-grant, or smoke-test commands without explicit user authorization and verification of the target. `make test` runs the live smoke test, which creates and deletes a collection and a temporary directory. Use an isolated scratch endpoint or mapped collection and data root.
- Deleting a mapped collection can also delete its guest collections. Do not assume a collection ID is a guest ID or delete collections as cleanup without verifying the target and obtaining authorization.
- Do not print, commit, overwrite, or expose credentials or real configuration. The config is executable Bash at `${GLOBUS_TOOLS_CONFIG_DIR:-$HOME/.config/globus-tools}/config.env`; it must be trusted, owned by the current user, and mode 600 or 400. Preserve these checks.
- Preserve the separation between interactive login and client authentication. The loader ignores inherited credentials, requires both `GLOBUS_CLIENT_ID` and `GLOBUS_CLIENT_SECRET` together, and translates them to the Globus CLI names. It rejects legacy config entries using `GLOBUS_CLI_CLIENT_ID` or `GLOBUS_CLI_CLIENT_SECRET`.
- `GLOBUS_DATA_ROOT` is the local directory containing projects and is also the default mapped-collection path. `GLOBUS_MAPPED_DATA_ROOT` overrides the mapped path when the namespaces differ. Preserve path validation and do not assume the two paths always match.
- Admin role assignment is not a sharing invitation: it can provision an unused identity, does not send an email, and requires Auth identity-lookup consent. Preserve identity selection and permission semantics; do not broaden access implicitly.
- Preserve directory-name validation, collection keyword matching, pagination failure detection, and cleanup safeguards. Do not weaken them to make tests pass.

## Validation

- Run `make test-local` for offline regression tests. It uses mock Globus commands and a temporary config; its nested smoke-test invocation also uses those mocks.
- Run `make lint` when ShellCheck is installed. `make install` creates `.venv` and installs the pinned dependencies from `requirements.txt`.
- `make test` outside the mocked local test is live and destructive. Run it only with explicit authorization after verifying the scratch configuration; never treat it as an ordinary offline test.
- When changing command behavior or configuration, update the nearby mocks/tests and `README.md` as appropriate. Do not change actual user configuration or Globus resources as a side effect of testing.