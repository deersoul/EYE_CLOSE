"""Serve the compiled Flutter game on loopback or the selected LAN address."""
from argparse import ArgumentParser
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from ipaddress import IPv4Interface, IPv4Address
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "build" / "web"


class LocalGame(SimpleHTTPRequestHandler):
    def list_directory(self, path):
        self.send_error(404)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--lan", type=IPv4Interface, metavar="IP/PREFIX",
                        help="Serve clients on this local IPv4 subnet only")
    address = parser.parse_args().lan or IPv4Interface("127.0.0.1/32")
    if not (root / "main.dart.js").is_file():
        raise SystemExit("Run flutter build web first.")

    class GameServer(ThreadingHTTPServer):
        def verify_request(self, request, client_address):
            return IPv4Address(client_address[0]) in address.network

    with GameServer((str(address.ip), 8765), partial(LocalGame, directory=root)) as server:
        print(f"http://{address.ip}:8765", flush=True)
        server.serve_forever()
