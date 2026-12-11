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

Edit the file privately and set `GLOBUS_ENDPOINT_ID`, `GLOBUS_MAPPED_COLLECTION_ID`, and `GLOBUS_DATA_ROOT`. The file is sourced as Bash, so quote values containing spaces or shell metacharacters. The absolute data root is the local directory containing project directories and is also used as the path within the mapped collection. If those paths differ, set `GLOBUS_MAPPED_DATA_ROOT` to the corresponding absolute path within the mapped collection. For configurations that previously relied on the default mapped path `/`, explicitly set `GLOBUS_MAPPED_DATA_ROOT=/` to preserve that behavior. The file must be owned by the service account and have mode 600 or 400. `GLOBUS_TOOLS_CONFIG_DIR` overrides the config directory. Existing `test.env` or `prod.env` files are no longer selected; migrate the desired settings to `config.env`.

For interactive authentication, omit `GLOBUS_CLIENT_ID` and `GLOBUS_CLIENT_SECRET`, then log in as the service account before running the tools:

```bash
.venv/bin/globus login
```

If the storage gateway's user credential belongs to a linked identity other than the login's primary identity, set `GLOBUS_IDENTITY_ID` in the config to that identity's UUID. Creation uses it as the guest collection owner and to select the matching user credential. Find linked identity UUIDs with `.venv/bin/globus whoami --format json`; omit the setting to use the current identity.

Some endpoints require additional consent: follow the CLI's instructions to authorize the endpoint or collection when prompted. For unattended client authentication, set both `GLOBUS_CLIENT_ID` and `GLOBUS_CLIENT_SECRET` in the config file; do not run `globus login` with client credentials set in the shell. The loader translates these names to the environment variables expected by Globus CLI. Rename the old `GLOBUS_CLI_CLIENT_ID` and `GLOBUS_CLI_CLIENT_SECRET` entries in existing configuration files; nonempty legacy values are rejected. Credentials inherited from the shell are ignored by these scripts so the config controls the authentication mode.

Use a separate test endpoint or mapped collection on scratch storage and a test identity or client credentials with permissions isolated from production. The logged-in identity or Globus client must have the endpoint and collection roles and any GCS user credentials required to create, list, and delete guest collections. Never commit real configuration or secrets; if a secret reaches Git history, rotate it. Config files are executable shell code, so only use trusted files.

## Usage

Directory arguments are single names without slashes or commas. Creation requires a display name and prints only the created collection ID to stdout; it does not read a metadata file.

```bash
./bin/create-collection.sh some-dir 'Project display name'
./bin/find-collections.sh some-dir
./bin/delete-collection.sh COLLECTION_ID
./bin/add-collection-role.sh COLLECTION_ID person@example.org activity_monitor
./bin/create-group.sh 'Research Project Collaborators'
./bin/add-group-member.sh GROUP_ID person@example.org member
./bin/create-permission.sh COLLECTION_ID --group GROUP_ID
./bin/create-permission.sh COLLECTION_ID --identity person@example.org
```

`create-group.sh` takes a group name and prints the new group ID. `add-group-member.sh` resolves an existing Globus identity by username (often an email address) and adds it with the required role `member`, `manager`, or `admin`. It fails if no single identity is found; it does not provision an identity. An email address that is not the person's Globus username will not necessarily resolve to their identity. Group managers and admins can manage group membership, so choose roles carefully.

`create-permission.sh` adds a read-only access rule at the root of the specified collection for either a group ID or an identity ID or Globus username. It does not verify that the collection belongs to the configured endpoint: verify the collection and principal before running it. Permissions are additive and existing access is not removed. The caller must be authorized to manage collection permissions and may need additional Globus consent. These wrappers use the configured authentication mode and do not run `globus login` themselves.

To look up a top-level key in a YAML file, use `yaml-value.sh` with the key followed by the file path. It prints strings as text and other values as YAML; missing keys, invalid YAML, and unreadable files produce an error. For example, use a metadata value as the display name:

```bash
display_name=$(./bin/yaml-value.sh project_name /path/to/project_metadata.yml) || exit 1
./bin/create-collection.sh some-dir "$display_name"
```

The YAML helper uses PyYAML from the project environment. Run `make install` after updating the dependencies.

Creation tags the collection with the directory name; lookup prints matching IDs, one per line. Delete accepts an explicit collection ID and immediately deletes it: verify the ID and environment first. Deleting a mapped collection can also delete its guest collections. Lookup requests collections page by page and fails if pagination does not advance or takes more than 60 seconds.

`add-collection-role.sh` assigns the specified collection role to an identity. Supported roles are `administrator`, `access_manager`, `activity_manager`, and `activity_monitor`; choose carefully because their privileges differ. The collection must be on the configured endpoint. The command looks up the supplied email as a Globus identity username and provisions an `unused` identity if none exists. This does not send an invitation email or register the person with an identity provider; they must authenticate with that identity before using Globus. If their Globus username differs from their email address, pass the username that Globus recognizes. The caller needs permission to view the collection on GCS, manage its roles through Transfer, and view/provision identities through Auth.

Globus permissions are additive: this command does not remove existing roles or permissions, including read ACLs created by the former `add-collection-admin.sh`. Existing direct, group, or linked-identity access may still grant write or sharing privileges and must be reviewed separately. Globus does not support a read-only sharing manager: its [access manager role](https://docs.globus.org/api/transfer/permissions/#roles) can share with others but implicitly grants read/write access. Assigning a role is not the same as granting a read-only data ACL.

For interactive authentication, the identity lookup requires additional consent beyond the default login. After logging in, request it using your own Globus username (not necessarily the administrator's email):

```bash
.venv/bin/globus session update --scope urn:globus:auth:scope:auth.globus.org:view_identities YOUR_GLOBUS_USERNAME
```

## Tests

`make test-local` runs offline checks using a mock CLI. `make lint` requires ShellCheck. The live smoke test creates and deletes a collection on the configured endpoint. Before running `make test`, verify that the config points to an isolated scratch endpoint or mapped collection and data root. With interactive authentication, run `.venv/bin/globus login` as the same user first. The test creates a unique directory and removes it after cleanup; if collection cleanup cannot be confirmed, it reports and retains the directory for manual inspection.
