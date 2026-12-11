import signal
import sys
import uuid

from globus_cli.login_manager import LoginManager

from find_collections import list_collections, report_timeout


def main():
    endpoint = sys.argv[1]
    signal.signal(signal.SIGTERM, report_timeout)
    manager = LoginManager()
    try:
        client = manager.get_gcs_client(endpoint_id=uuid.UUID(endpoint))
        for collection in list_collections(client):
            print(f"{collection.get('display_name', '')}\t{', '.join(collection.get('keywords') or [])}")
    finally:
        manager.close()


if __name__ == "__main__":
    main()