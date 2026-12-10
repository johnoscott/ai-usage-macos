#!/usr/bin/env python3
"""tools/docs-serve.py — preview docs/ locally the way GitHub Pages serves it: under the project path
(/ai-usage-macos/) and with clean URLs (/ai-usage-macos/claude-code serves claude-code.html). Plain
`python3 -m http.server` would break every chapter link. Binds 127.0.0.1 only. Run: make docs-preview."""
import functools, http.server, os, posixpath, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, 'docs')
PREFIX = '/ai-usage-macos/'
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8000


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split('?', 1)[0].split('#', 1)[0]
        if path in ('/', PREFIX[:-1]):
            self.send_response(302)
            self.send_header('Location', PREFIX)
            self.end_headers()
            return
        if not path.startswith(PREFIX):
            self.send_error(404, 'Outside %s (GitHub Pages serves the site under the project path)' % PREFIX)
            return
        rest = path[len(PREFIX):]
        local = os.path.join(DOCS, *[p for p in posixpath.normpath('/' + rest).split('/') if p])
        if rest and not os.path.exists(local) and os.path.exists(local + '.html'):
            rest += '.html'                       # a clean URL, as GitHub Pages resolves it
        self.path = '/' + rest
        super().do_GET()

    do_HEAD = do_GET


if __name__ == '__main__':
    handler = functools.partial(Handler, directory=DOCS)
    with http.server.ThreadingHTTPServer(('127.0.0.1', PORT), handler) as httpd:
        print('docs preview: http://127.0.0.1:%d%s  (Ctrl-C to stop)' % (PORT, PREFIX))
        httpd.serve_forever()
