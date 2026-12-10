import sys
import uuid

from globus_cli.login_manager import LoginManager


def find_collections(client, mapped_collection, directory):
    marker = None
    seen_markers = set()
    matches = []
    while True:
        options = {"mapped_collection_id": mapped_collection, "page_size": 100}
        if marker is not None:
            options["marker"] = marker
        page = client.get_collection_list(**options)
        matches.extend(
            collection["id"] for collection in page["data"]
            if directory in (collection.get("keywords") or [])
        )
        if not page.get("has_next_page", False):
            return matches
        marker = page.get("marker")
        if not marker or marker in seen_markers:
            raise RuntimeError("Collection listing returned a missing or repeated page marker")
        seen_markers.add(marker)


def main():
    endpoint, mapped_collection, directory = sys.argv[1:]
    manager = LoginManager()
    try:
        client = manager.get_gcs_client(endpoint_id=uuid.UUID(endpoint))
        for collection_id in find_collections(client, mapped_collection, directory):
            print(collection_id)
    finally:
        manager.close()


if __name__ == "__main__":
    main()