# Proxy davanti a llama-server: imposta reasoning_effort per tutte le richieste che passano da qui (es. assistente vocale)
import http.client, http.server, json, os, socketserver
UP_HOST = os.environ.get("UP_HOST", "127.0.0.1"); UP_PORT = int(os.environ.get("UP_PORT", "8080"))
LISTEN = os.environ.get("LISTEN", "0.0.0.0"); PORT = int(os.environ.get("PORT", "8092"))
def effort():
    v = os.environ.get("EFFORT", "low")
    try: return float(v)
    except ValueError: return v
SKIP = {"connection", "keep-alive", "transfer-encoding", "content-length", "host"}
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): pass
    def _go(self):
        n = int(self.headers.get("Content-Length") or 0); body = self.rfile.read(n) if n else b""
        if self.command == "POST" and body and "chat/completions" in self.path:
            try:
                d = json.loads(body); k = d.get("chat_template_kwargs") or {}
                k.setdefault("reasoning_effort", effort()); d["chat_template_kwargs"] = k
                body = json.dumps(d).encode()
            except Exception: pass
        hdr = {k: v for k, v in self.headers.items() if k.lower() not in SKIP}
        if body: hdr["Content-Length"] = str(len(body))
        c = http.client.HTTPConnection(UP_HOST, UP_PORT, timeout=600)
        c.request(self.command, self.path, body=body or None, headers=hdr); r = c.getresponse()
        self.send_response(r.status)
        for k, v in r.getheaders():
            if k.lower() not in SKIP: self.send_header(k, v)
        cl = r.getheader("Content-Length")
        if cl is not None:
            self.send_header("Content-Length", cl); self.end_headers(); self.wfile.write(r.read())
        else:
            self.send_header("Transfer-Encoding", "chunked"); self.end_headers()
            while True:
                ch = r.read1(65536)
                if not ch: break
                self.wfile.write(b"%x\r\n%s\r\n" % (len(ch), ch)); self.wfile.flush()
            self.wfile.write(b"0\r\n\r\n")
        c.close()
    do_GET = do_POST = _go
class S(socketserver.ThreadingMixIn, http.server.HTTPServer): daemon_threads = True
S((LISTEN, PORT), H).serve_forever()
