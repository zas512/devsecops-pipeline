import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit
from urllib3.util import parse_url


def hostname(value):
    url = parse_url(value)
    if url.scheme not in ("http", "https") or not url.host or url.auth:
        raise ValueError("Expected an HTTP(S) URL without credentials")
    return url.host


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        route = urlsplit(self.path)
        status = 200
        if route.path == "/health":
            data = {"status": "ok"}
        elif route.path == "/hostname":
            try:
                data = {"hostname": hostname(parse_qs(route.query).get("url", [""])[0])}
            except ValueError:
                status, data = 400, {"error": "Invalid URL"}
        else:
            status, data = 404, {"error": "Not found"}
        body = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
