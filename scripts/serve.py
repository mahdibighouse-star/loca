"""Local preview server: python3 scripts/serve.py [port]. Serves the repo like the live site, /ma/pro/ and /ma/app/ included."""
import functools, http.server, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

class Handler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        for app in ('/pro/', '/app/'):
            if path.startswith('/ma' + app): path = path[3:]       # /ma/pro/... is the owner app, like the live rewrite
        return super().translate_path(path)

    def end_headers(self):
        self.send_header('Cache-Control', 'no-store')                # always the files on disk while editing
        super().end_headers()

port = int(sys.argv[1]) if len(sys.argv) > 1 else 8741
http.server.ThreadingHTTPServer(('', port), functools.partial(Handler, directory=str(ROOT))).serve_forever()
