import signal
import sys
import uuid

from globus_cli.login_manager import LoginManager

from find_collections import list_collections, report_timeout


def main():
    endpoint, mapped_collection = sys.argv[1:]
    signal.signal(signal.SIGTERM, report_timeout)
    manager = LoginManager()
    try:
        client = manager.get_gcs_client(endpoint_id=uuid.UUID(endpoint))
        for collection in list_collections(client, mapped_collection):
            print(f"{collection['id']}\t{', '.join(collection.get('keywords') or [])}\t{collection.get('display_name', '')}")
    finally:
        manager.close()


if __name__ == "__main__":
    main()