import re
import sys
import uuid

import globus_sdk
from globus_sdk.scopes import AuthScopes

from globus_cli.login_manager import LoginManager
from globus_cli.login_manager.errors import MissingLoginError


EMAIL_RE = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")


def add_collection_admin(manager, endpoint_id, collection_id, email):
    if not EMAIL_RE.fullmatch(email):
        raise ValueError(f"Invalid email address: {email}")

    manager.add_requirement(AuthScopes.resource_server, [AuthScopes.view_identities])
    manager.assert_logins(AuthScopes.resource_server)

    auth_client = manager.get_auth_client()
    identities = auth_client.get_identities(usernames=email, provision=True)["identities"]
    if len(identities) != 1 or not identities[0].get("id"):
        raise RuntimeError(f"Globus Auth did not return an identity for {email}")
    identity_id = uuid.UUID(identities[0]["id"])

    gcs_client = manager.get_gcs_client(endpoint_id=endpoint_id)
    role = gcs_client.create_role(
        globus_sdk.GCSRoleDocument(
            collection=collection_id,
            principal=f"urn:globus:auth:identity:{identity_id}",
            role="administrator",
        )
    )
    return identity_id, role


def main():
    if len(sys.argv) != 4:
        raise SystemExit("Usage: add_collection_admin.py <endpoint ID> <collection ID> <email>")
    endpoint_id, collection_id, email = sys.argv[1:]
    endpoint_id = uuid.UUID(endpoint_id)
    collection_id = uuid.UUID(collection_id)

    manager = LoginManager()
    try:
        try:
            identity_id, role = add_collection_admin(manager, endpoint_id, collection_id, email)
        except MissingLoginError as error:
            if AuthScopes.resource_server not in error.missing_servers:
                raise
            raise SystemExit(
                "Globus Auth login or identity-lookup consent is missing. "
                "Run '.venv/bin/globus login' if needed, then run:\n\n"
                "  .venv/bin/globus session update --scope "
                f"{AuthScopes.view_identities} YOUR_GLOBUS_USERNAME\n\n"
                "Replace YOUR_GLOBUS_USERNAME with your own Globus username."
            ) from error
        print(f"Granted administrator role to {email} (identity {identity_id})")
        if role.get("id"):
            print(f"Role ID: {role['id']}")
    finally:
        manager.close()


if __name__ == "__main__":
    main()