import os


class LoginManager:
    def get_gcs_client(self, *, endpoint_id):
        return MockClient()

    def close(self):
        pass


class MockClient:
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