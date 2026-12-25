#!/usr/bin/env python3
"""Start a local Godot AI editor + authenticated MCP bridge; never export it."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import re
import select
import shutil
import signal
import socket
import subprocess as sp
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "project.godot"
ADDON = ROOT / "addons/godot_ai"
STATE = ROOT / ".godot/nbz-godot-ai"
BACKUP = STATE / "project.godot.original"
UPSTREAM = "https://github.com/hi-godot/godot-ai.git"
COMMIT = "2e4e5605e6d300d8b9ba4fdef4e965e299128f25"
VERSION = "4.6.2"
CUTOFF = "2026-12-15T14:25:37Z"
PLUGIN = 'enabled=PackedStringArray("res://addons/godot_ai/plugin.cfg")'
HELPER = '_mcp_game_helper="*res://addons/godot_ai/runtime/game_helper.gd"'
ENV = os.environ.copy()
ENV.update(GODOT_AI_ALLOW_HEADLESS="1", GODOT_AI_DISABLE_TELEMETRY="true",
           FASTMCP_CHECK_FOR_UPDATES="off")
if Path(ENV.get("CODEX_PROXY_CERT", "/nonexistent")).is_file():
    ENV.setdefault("GIT_SSL_CAINFO", ENV["CODEX_PROXY_CERT"])
    ENV.setdefault("SSL_CERT_FILE", ENV["CODEX_PROXY_CERT"])
# The upstream uses a private, rotating capability. No tokens on stdout or in Git.
UV = ["uvx", "--isolated", "--no-config", "--no-env-file", "--no-sources",
      "--no-build", "--index-strategy", "first-index", "--keyring-provider", "disabled",
      "--exclude-newer", CUTOFF, "--exclude-newer-package", "godot-ai=false",
      "--python", ">=3.11,<3.15", "--index", "https://pypi.org/simple",
      "--default-index", "https://pypi.org/simple", "--find-links",
      "https://pypi.org/simple/godot-ai/", "--from", f"godot-ai=={VERSION}", "godot-ai"]


def note(message):
    print(message, file=sys.stderr, flush=True)


def run(args, cwd=ROOT, timeout=180):
    sp.run(args, cwd=cwd, env=ENV, check=True, stdout=sys.stderr, timeout=timeout)


def settings(text):
    result, section = {}, ""
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
        elif "=" in line and not line.startswith(";"):
            key, value = line.split("=", 1)
            result[(section, key.strip())] = value.strip()
    return result


def remove_our_settings(text):
    # Preserve all unrelated project settings even if Godot rewrites formatting.
    sections = re.split(r"(?m)(?=^\[[^\n]+\]\s*$)", text)
    out = []
    for part in sections:
        lines = part.splitlines(keepends=True)
        if not lines:
            continue
        header = lines[0].strip()
        target = {"[editor_plugins]": PLUGIN, "[autoload]": HELPER}.get(header)
        if target:
            lines = [line for line in lines if line.strip() != target]
            if not any(line.strip() and not line.lstrip().startswith(";") for line in lines[1:]):
                continue
        out.extend(lines)
    return "".join(out)


def cleanup():
    if not BACKUP.exists():
        return
    original = BACKUP.read_text()
    current = PROJECT.read_text()
    stripped = remove_our_settings(current)
    # If only our settings changed, restore exact original bytes; otherwise retain
    # the user's other settings rather than discarding edits during an MCP session.
    before, after = settings(original), settings(stripped)
    # Godot 4.8 removes these explicit default values when enabling an editor
    # plugin; they are part of our committed Android config and must survive.
    normalized = {(("rendering", "renderer/rendering_method.mobile"), '"mobile"'),
                  (("display", "window/handheld/orientation"), "0")}
    if not (after.items() - before.items()) and (before.items() - after.items()) <= normalized:
        PROJECT.write_text(original)
    else:
        PROJECT.write_text(stripped)
        note("Project settings changed during MCP session; preserved unrelated edits. Review git diff.")
    if ADDON.exists():
        if ADDON.is_symlink():
            raise RuntimeError("Unexpected add-on symlink; refusing removal")
        shutil.rmtree(ADDON)
    BACKUP.unlink()
    note("Godot AI local session cleaned; review git status before committing.")


def setup():
    if BACKUP.exists() or ADDON.exists():
        raise RuntimeError("Existing Godot AI state/add-on. Use --recover only for an interrupted managed session.")
    original = PROJECT.read_text()
    if 'config/name="NOWHERE: BELOW ZERO"' not in original:
        raise RuntimeError("This launcher is only for NOWHERE: BELOW ZERO")
    if "[editor_plugins]" in original or "_mcp_game_helper" in original:
        raise RuntimeError("Existing editor plugin configuration; manual integration required")
    run(["git", "diff", "--quiet", "HEAD", "--", "project.godot"])
    for executable in ("git", "godot", "uvx"):
        if not shutil.which(executable):
            raise RuntimeError(f"Missing {executable}")
    cache = STATE / "upstream"
    if not cache.exists():
        cache.mkdir()
        try:
            run(["git", "init", "-q"], cache)
            run(["git", "fetch", "--depth", "1", UPSTREAM, COMMIT], cache)
            run(["git", "checkout", "--detach", COMMIT], cache)
        except BaseException:
            shutil.rmtree(cache)
            raise
    head = sp.check_output(["git", "rev-parse", "HEAD"], cwd=cache, text=True).strip()
    if head != COMMIT:
        raise RuntimeError("Upstream cache commit mismatch")
    run(["git", "diff", "--quiet", "HEAD", "--", "plugin"], cache)
    source = cache / "plugin/addons/godot_ai"
    if f'version="{VERSION}"' not in (source / "plugin.cfg").read_text():
        raise RuntimeError("Version mismatch")
    # Warm the pinned package before touching project files.
    run(UV + ["--version"])
    BACKUP.write_text(original)
    try:
        shutil.copytree(source, ADDON)
        PROJECT.write_text(original.rstrip() + "\n\n[editor_plugins]\n" + PLUGIN + "\n")
    except BaseException:
        cleanup()
        raise


def wait_port(server, timeout=90):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if server.poll() is not None:
            raise RuntimeError("Godot AI backend exited; see server.log")
        try:
            with socket.create_connection(("127.0.0.1", 8642), 1):
                return
        except OSError:
            time.sleep(0.5)
    raise RuntimeError("MCP backend not ready")


def check_ports():
    for port in (8642, 9500):
        with socket.socket() as sock:
            sock.bind(("127.0.0.1", port))


def stop(process):
    if process and process.poll() is None:
        process.terminate()
        try:
            process.wait(15)
        except sp.TimeoutExpired:
            process.kill()
            process.wait()


def request(bridge, ident, method, params):
    bridge.stdin.write(json.dumps({"jsonrpc": "2.0", "id": ident, "method": method, "params": params}) + "\n")
    bridge.stdin.flush()
    deadline = time.monotonic() + 90
    while time.monotonic() < deadline:
        if not select.select([bridge.stdout], [], [], 1)[0]:
            continue
        line = bridge.stdout.readline()
        if not line:
            raise RuntimeError("MCP bridge closed")
        response = json.loads(line)
        if response.get("id") == ident:
            if "error" in response or response.get("result", {}).get("isError"):
                raise RuntimeError(str(response)[:1000])
            return response["result"]
    raise TimeoutError(method)


def exercise(bridge, call):
    request(bridge, 1, "initialize", {"protocolVersion": "2025-03-26", "capabilities": {},
                                      "clientInfo": {"name": "nbz-cloud", "version": "1"}})
    bridge.stdin.write(json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized"}) + "\n")
    bridge.stdin.flush()
    tools = request(bridge, 2, "tools/list", {})["tools"]
    for i in range(3, 83):
        result = request(bridge, i, "tools/call", {"name": "session_manage", "arguments": {"op": "list"}})
        sessions = result.get("structuredContent", {}).get("sessions", [])
        matches = [s for s in sessions if Path(s["project_path"]).resolve() == ROOT and s.get("readiness") == "ready"]
        if len(matches) == 1:
            session = matches[0]
            break
        time.sleep(1)
    else:
        raise RuntimeError("Expected project did not connect")
    if call:
        name, raw = call
        arguments = json.loads(raw)
        if not isinstance(arguments, dict):
            raise ValueError("Tool arguments must be a JSON object")
        if name not in {"session_manage", "session_activate"}:
            arguments["session_id"] = session["session_id"]
        print(json.dumps(request(bridge, 90, "tools/call", {"name": name, "arguments": arguments}), ensure_ascii=False))
    else:
        result = request(bridge, 90, "tools/call", {"name": "editor_state", "arguments": {"session_id": session["session_id"]}})
        state = result["structuredContent"]
        assert state["project_name"] == "NOWHERE: BELOW ZERO" and state["readiness"] == "ready"
        assert session["plugin_version"] == session["server_version"] == VERSION
        print(json.dumps({"tools": len(tools), "project": state["project_name"],
                          "scene": state["current_scene"], "godot": state["godot_version"],
                          "godot_ai": VERSION, "status": "MCP_SMOKE_PASS"}, ensure_ascii=False))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--smoke", action="store_true", help="read-only MCP handshake and project identity test")
    mode.add_argument("--call", nargs=2, metavar=("TOOL", "JSON"), help="invoke a tool from a cloud shell")
    mode.add_argument("--recover", action="store_true", help="restore managed local state after interruption; only with editor stopped")
    args = parser.parse_args()
    STATE.mkdir(parents=True, exist_ok=True)
    with (STATE / "lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        if args.recover:
            check_ports()
            cleanup()
            return
        check_ports()
        setup()
        server = editor = bridge = None
        try:
            with (STATE / "server.log").open("w") as sl, (STATE / "editor.log").open("w") as el:
                server = sp.Popen(UV + ["--transport", "streamable-http", "--port", "8642", "--ws-port", "9500"], env=ENV, stdout=sl, stderr=sl)
                wait_port(server)
                editor = sp.Popen(["godot", "--headless", "--editor", "--path", str(ROOT)], env=ENV, stdout=el, stderr=el)
                bridge_args = UV + ["attach", "--port", "8642", "--ws-port", "9500", "--disable-telemetry"]
                if args.smoke or args.call:
                    bridge = sp.Popen(bridge_args, env=ENV, stdin=sp.PIPE, stdout=sp.PIPE, text=True, bufsize=1)
                    exercise(bridge, args.call)
                else:
                    # No status messages on stdout: it's exclusively MCP JSON-RPC.
                    bridge = sp.Popen(bridge_args, env=ENV)
                    if bridge.wait() != 0:
                        raise RuntimeError("MCP bridge failed")
        finally:
            for process in (bridge, editor, server):
                stop(process)
            cleanup()


if __name__ == "__main__":
    def interrupted(*_):
        raise KeyboardInterrupt
    signal.signal(signal.SIGTERM, interrupted)
    try:
        main()
    except (Exception, KeyboardInterrupt) as exc:
        note(f"Godot AI: {type(exc).__name__}: {exc}")
        sys.exit(1)
