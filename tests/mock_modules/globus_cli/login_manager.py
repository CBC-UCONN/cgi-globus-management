import os

__path__ = [os.path.join(os.path.dirname(__file__), "login_manager")]


class LoginManager:
    def add_requirement(self, resource_server, scopes):
        assert resource_server == "auth.globus.org"

    def assert_logins(self, *resource_servers, login_context=None):
        assert "auth.globus.org" in resource_servers
        if os.environ.get("MOCK_MISSING_AUTH") == "1":
            from globus_cli.login_manager.errors import MissingLoginError
            raise MissingLoginError(["auth.globus.org"])

    def get_auth_client(self):
        return MockAuthClient()

    def get_gcs_client(self, *, endpoint_id):
        return MockClient()

    def close(self):
        pass


class MockClient:
    def create_role(self, role):
        assert role["role"] == "administrator"
        assert role["principal"].startswith("urn:globus:auth:identity:")
        with open(os.environ["MOCK_ROLE_STATE"], "w") as role_file:
            role_file.write(str(role))
        return {"id": "mock-role-id"}

    def get_collection_list(self, **options):
        if os.environ.get("MOCK_REPEAT_MARKER") == "1":
            return {"data": [], "has_next_page": True, "marker": "same"}
        if os.environ.get("MOCK_FULL_LIST") == "1":
            if "marker" not in options:
                return {"data": [{"id": str(index), "keywords": []} for index in range(25)],
                        "has_next_page": True, "marker": "next"}
            return {"data": [{"id": "later-id", "keywords": ["example"]}], "has_next_page": False}
        state = os.environ["MOCK_STATE"]
        if os.path.exists(state):
            with open(state) as state_file:
                return {"data": [{"id": "mock-id", "keywords": [state_file.read()]}], "has_next_page": False}
        return {"data": [], "has_next_page": False}


class MockAuthClient:
    def get_identities(self, *, usernames, provision):
        assert usernames.endswith("@example.test")
        assert provision is True
        return {"identities": [{"id": "00000000-0000-0000-0000-000000000099", "status": "unused"}]}