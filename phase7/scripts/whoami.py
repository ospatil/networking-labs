# whoami.py PORT NAME
# Answers every HTTP request with the server's name and the address the request
# came from, so you can see which node answered and whether a NAT changed the source.
import http.server
import sys

port, name = int(sys.argv[1]), sys.argv[2]


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        body = f"{name} sees you as {self.client_address[0]}\n".encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


http.server.ThreadingHTTPServer(("", port), Handler).serve_forever()
