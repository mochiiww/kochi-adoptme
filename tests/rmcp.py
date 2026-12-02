#!/usr/bin/env python3
"""Minimal stdio JSON-RPC client for real-mcp.exe (Roblox executor bridge).

Usage:
    python rmcp.py list
    python rmcp.py call <tool_name> '<json args>'
    python rmcp.py call <tool_name> -        # read json args from stdin
"""
import json
import os
import subprocess
import sys
import time

EXE = r"C:/Users/azka1/AppData/Local/Real/data/mcp/real-mcp.exe"


class Client:
    def __init__(self, exe=EXE):
        self.p = subprocess.Popen(
            [exe],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            bufsize=1,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        self._id = 0
        self.request("initialize", {
            "protocolVersion": "2024-11-05",
            "capabilities": {},
            "clientInfo": {"name": "kochi-harness", "version": "1.0"},
        })
        self.notify("notifications/initialized", {})

    def _write(self, obj):
        self.p.stdin.write(json.dumps(obj) + "\n")
        self.p.stdin.flush()

    def notify(self, method, params):
        self._write({"jsonrpc": "2.0", "method": method, "params": params})

    def request(self, method, params, timeout=120):
        self._id += 1
        rid = self._id
        self._write({"jsonrpc": "2.0", "id": rid, "method": method, "params": params})
        deadline = time.time() + timeout
        while time.time() < deadline:
            line = self.p.stdout.readline()
            if not line:
                raise RuntimeError("server closed stdout")
            line = line.strip()
            if not line:
                continue
            try:
                msg = json.loads(line)
            except json.JSONDecodeError:
                continue
            if msg.get("id") == rid:
                if "error" in msg:
                    raise RuntimeError(json.dumps(msg["error"]))
                return msg.get("result")
        raise TimeoutError(f"{method} timed out after {timeout}s")

    def tools(self):
        return self.request("tools/list", {})["tools"]

    def call(self, name, args, timeout=180):
        return self.request("tools/call", {"name": name, "arguments": args}, timeout=timeout)

    def close(self):
        try:
            self.p.stdin.close()
        except Exception:
            pass
        try:
            self.p.terminate()
        except Exception:
            pass


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    cmd = sys.argv[1]
    c = Client()
    try:
        if cmd == "list":
            for t in c.tools():
                print("-", t["name"], "::", (t.get("description") or "").split("\n")[0][:100])
        elif cmd == "call":
            name = sys.argv[2]
            raw = sys.stdin.read() if sys.argv[3] == "-" else sys.argv[3]
            args = json.loads(raw) if raw.strip() else {}
            res = c.call(name, args)
            out = []
            for item in res.get("content", []):
                if item.get("type") == "text":
                    out.append(item.get("text", ""))
                else:
                    out.append(json.dumps(item))
            print("\n".join(out))
        else:
            print("unknown command", cmd)
            return 1
    finally:
        c.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
