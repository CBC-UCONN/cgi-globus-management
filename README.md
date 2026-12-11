# Globus collection tools

Manage Globus Connect Server v5 guest collections using a single configuration file. Commands print the configured endpoint and mapped collection to stderr.

## Install

```bash
git clone <repo> ~/globus-tools
cd ~/globus-tools
make install
```

Use `module load python/<version>` for a specific interpreter. The virtual environment records its interpreter path; if that Python is removed or rebuilt, recreate the environment with `rm -rf .venv && make install`. For upgrades, change the version in [requirements.txt](requirements.txt), run `make install`, and test against the test endpoint first.

## Configuration
Create a private configuration file outside the repository (do not overwrite an existing configuration):

### Test Configuration
```bash
mkdir -p ~/.config/globus-tools
chmod 700 ~/.config/globus-tools
install -m 600 config/test.env.example ~/.config/globus-tools/config.env
```

### Production Configuration
```bash
mkdir -p ~/.config/globus-tools
chmod 700 ~/.config/globus-tools
install -m 600 config/prod.env.example ~/.config/globus-tools/config.env
```

Edit the file privately and set `GLOBUS_ENDPOINT_ID` and `GLOBUS_MAPPED_COLLECTION_ID`. The file is sourced as Bash, so quote values containing spaces or shell metacharacters. `GLOBUS_DATA_ROOT` is the absolute local directory containing project directories and defaults to `/`. `GLOBUS_MAPPED_DATA_ROOT` is the corresponding absolute path within the mapped collection and also defaults to `/`; set it when the mapped path differs. The file must be owned by the service account and have mode 600 or 400. `GLOBUS_TOOLS_CONFIG_DIR` overrides the config directory.

For interactive authentication, omit `GLOBUS_CLIENT_ID` and `GLOBUS_CLIENT_SECRET`, then log in as the service account before running the tools:

```bash
.venv/bin/globus login
```

If the storage gateway's user credential belongs to a linked identity other than the login's primary identity, set `GLOBUS_IDENTITY_ID` in the config to that identity's UUID. Creation uses it as the guest collection owner and to select the matching user credential. Find linked identity UUIDs with `.venv/bin/globus whoami --format json`; omit the setting to use the current identity.

Some endpoints require additional consent: follow the CLI's instructions to authorize the endpoint or collection when prompted. For unattended client authentication, set both `GLOBUS_CLIENT_ID` and `GLOBUS_CLIENT_SECRET` in the config file; do not run `globus login` with client credentials set in the shell. The loader translates these names to the environment variables expected by Globus CLI. Rename the old `GLOBUS_CLI_CLIENT_ID` and `GLOBUS_CLI_CLIENT_SECRET` entries in existing configuration files; nonempty legacy values are rejected. Credentials inherited from the shell are ignored by these scripts so the config controls the authentication mode.

## Usage

Place `project_metadata.yml` with a top-level `project_name` in the directory under the configured root. Directory arguments are single names without slashes or commas.

```bash
./bin/create-collection.sh some-dir
./bin/list-collections.sh
./bin/find_collections.sh some-dir
./bin/delete-collection.sh COLLECTION_ID
./bin/delete-group.sh GROUP_ID
./bin/add-collection-role.sh COLLECTION_ID person@example.org access_manager
```

Creation tags the collection with the directory name; lookup prints matching IDs, one per line. Delete accepts an explicit collection ID and immediately deletes it: verify the ID and environment first. Deleting a mapped collection can also delete its guest collections. Lookup requests collections page by page and fails if pagination does not advance or takes more than 60 seconds.

`delete-group.sh` deletes the group identified by its explicit group ID. Verify the group ID and authentication context before running it.

`list-collections.sh` lists guest collections under the configured mapped collection that are visible to the authenticated identity, one per line. Each line contains the collection ID, comma-separated keywords, and display name, separated by tabs; collections without keywords have an empty second field. It reads all pages and fails if pagination does not advance or takes more than 60 seconds; access permissions may limit which collections are visible.

`add-collection-role.sh` assigns the specified role (`administrator`, `access_manager`, `activity_manager`, or `activity_monitor`) to an identity on a collection on the configured endpoint, using the GCS API. It looks up the email as a Globus identity username and provisions an `unused` identity if no identity exists for it. This does not send an invitation email or register the person with an identity provider; the person must authenticate with that identity before using Globus. If their Globus username differs from their email address, pass the username that Globus recognizes. The caller needs permission to view and manage roles on the collection through GCS, and view/provision identities through Auth.

Globus permissions are additive: this command does not remove existing roles or permissions. Existing direct, group, or linked-identity access may grant additional privileges and must be reviewed separately. The [access manager role](https://docs.globus.org/api/transfer/permissions/#roles) can share with others and implicitly grants read/write access; it is not read-only.

For interactive authentication, the identity lookup requires additional consent beyond the default login. After logging in, request it using your own Globus username (not necessarily the administrator's email):

```bash
.venv/bin/globus session update --scope urn:globus:auth:scope:auth.globus.org:view_identities YOUR_GLOBUS_USERNAME
```

## Tests

`make test-local` runs offline checks using a mock CLI. `make lint` requires ShellCheck. The live smoke test creates and deletes a collection on the configured endpoint. Before running `make test`, verify that the config points to an isolated scratch endpoint or mapped collection and data root. With interactive authentication, run `.venv/bin/globus login` as the same user first. The test creates a unique directory and removes it after cleanup; if collection cleanup cannot be confirmed, it reports and retains the directory for manual inspection.
