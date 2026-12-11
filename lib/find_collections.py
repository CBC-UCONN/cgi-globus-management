import signal
import sys
import uuid

from globus_cli.login_manager import LoginManager


lookup_stage = "initializing collection lookup"


def report_timeout(signum, frame):
    print(f"Collection lookup interrupted while {lookup_stage}", file=sys.stderr)
    raise SystemExit(128 + signum)


def list_collections(client, mapped_collection=None):
    global lookup_stage
    marker = None
    seen_markers = set()
    collections = []
    while True:
        options = {"page_size": 100}
        if mapped_collection is not None:
            options["mapped_collection_id"] = mapped_collection
        if marker is not None:
            options["marker"] = marker
        lookup_stage = f"requesting collection page {len(seen_markers) + 1}"
        page = client.get_collection_list(**options)
        collections.extend(page["data"])
        if not page.get("has_next_page", False):
            return collections
        marker = page.get("marker")
        if not marker or marker in seen_markers:
            raise RuntimeError("Collection listing returned a missing or repeated page marker")
        seen_markers.add(marker)


def find_collections(client, mapped_collection, directory):
    return [
        collection["id"] for collection in list_collections(client, mapped_collection)
        if directory in (collection.get("keywords") or [])
    ]


def main():
    global lookup_stage
    endpoint, mapped_collection, directory = sys.argv[1:]
    signal.signal(signal.SIGTERM, report_timeout)
    manager = LoginManager()
    try:
        lookup_stage = "initializing the GCS client"
        client = manager.get_gcs_client(endpoint_id=uuid.UUID(endpoint))
        for collection_id in find_collections(client, mapped_collection, directory):
            print(collection_id)
    finally:
        manager.close()


if __name__ == "__main__":
    main()