#!/usr/bin/env python3
"""
NetworkWay - Analizador Wi-Fi 2.4 GHz (Linux backend)
Zero external dependencies (Python 3 stdlib).
Outputs the exact same JSON schema and local HTTP API as scanner.ps1.
"""

from __future__ import annotations

import argparse
import datetime
import http.server
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import threading
import urllib.parse
import webbrowser
from pathlib import Path


def freq_to_ch24(freq_mhz: int) -> int:
    if freq_mhz == 2484:
        return 14
    if 2412 <= freq_mhz <= 2472:
        return (freq_mhz - 2407) // 5
    return 0


def ch24_to_freq(ch: int) -> int:
    if ch == 14:
        return 2484
    if 1 <= ch <= 13:
        return 2407 + ch * 5
    return 0


def rssi_to_quality(rssi: int) -> int:
    return max(0, min(100, (rssi + 100) * 2))


def run_cmd(cmd, timeout=12):
    try:
        proc = subprocess.run(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            timeout=timeout,
        )
        return proc.returncode, proc.stdout, proc.stderr
    except FileNotFoundError:
        return 127, "", "command not found"
    except subprocess.TimeoutExpired:
        return 124, "", "timeout"
    except Exception as exc:
        return 1, "", str(exc)


def detect_wifi_iface(preferred: str = "") -> str:
    if preferred:
        return preferred

    # 1. Check /sys/class/net/*/wireless
    net_dir = Path("/sys/class/net")
    if net_dir.is_dir():
        candidates = []
        for entry in sorted(net_dir.iterdir()):
            if (entry / "wireless").exists():
                oper = ""
                try:
                    oper = (entry / "operstate").read_text().strip()
                except OSError:
                    pass
                candidates.append((0 if oper == "up" else 1, entry.name))
        if candidates:
            candidates.sort()
            return candidates[0][1]

    # 2. Fallback: iw dev
    if shutil.which("iw"):
        rc, out, _ = run_cmd(["iw", "dev"])
        if rc == 0:
            m = re.search(r"Interface\s+(\S+)", out)
            if m:
                return m.group(1)

    return ""


def parse_iw_output(raw: str, iface: str, engine: str) -> dict:
    networks = []
    ignored_5ghz = 0

    blocks = re.split(r"(?m)^BSS\s+([0-9a-fA-F:]{17})", raw)
    # blocks = [preamble, bssid1, body1, bssid2, body2, ...]
    for i in range(1, len(blocks) - 1, 2):
        bssid = blocks[i].upper()
        body = blocks[i + 1]

        freq_m = re.search(r"freq:\s*(\d+)", body)
        freq_mhz = int(freq_m.group(1)) if freq_m else 0
        ch = freq_to_ch24(freq_mhz)
        if ch == 0:
            if freq_mhz > 0:
                ignored_5ghz += 1
            continue

        ssid_m = re.search(r"(?m)^\s*SSID:\s*(.*)$", body)
        ssid = ssid_m.group(1).strip() if ssid_m else ""
        if not ssid or all(c == "\x00" for c in ssid):
            ssid = "<Red oculta>"

        sig_m = re.search(r"signal:\s*(-?\d+(?:\.\d+)?)\s*dBm", body)
        rssi = int(round(float(sig_m.group(1)))) if sig_m else -80

        # Channel width from HT operation
        width = 20
        width_detail = "20 MHz"
        sta_wide = bool(re.search(r"STA channel width:\s*any", body, re.IGNORECASE))
        sec_m = re.search(r"secondary channel offset:\s*(\S+)", body, re.IGNORECASE)
        if sec_m and (sta_wide or "STA channel width" not in body):
            sec = sec_m.group(1).lower()
            if sec == "above":
                width = 40
                width_detail = "40 MHz (+)"
            elif sec == "below":
                width = 40
                width_detail = "40 MHz (-)"

        # BSS Load (QBSS)
        qbss = None
        stations = None
        st_m = re.search(r"station count:\s*(\d+)", body)
        cu_m = re.search(r"channel utilisation:\s*(\d+)/255", body)
        if st_m:
            stations = int(st_m.group(1))
        if cu_m:
            qbss = int(round(int(cu_m.group(1)) * 100.0 / 255.0))

        # PHY generation inference
        if "EHT capabilities" in body:
            phy = "Wi-Fi 7 (be)"
        elif "HE capabilities" in body:
            phy = "Wi-Fi 6 (ax)"
        elif "VHT capabilities" in body:
            phy = "Wi-Fi 5 (ac)"
        elif "HT capabilities" in body:
            phy = "Wi-Fi 4 (n)"
        elif "ERP:" in body:
            phy = "802.11g"
        else:
            phy = "802.11b"

        networks.append({
            "ssid": ssid,
            "bssid": bssid,
            "rssi": rssi,
            "linkQuality": rssi_to_quality(rssi),
            "channel": ch,
            "freqMhz": freq_mhz,
            "width": width,
            "widthDetail": width_detail,
            "qbss": qbss,
            "stations": stations,
            "phy": phy,
            "band": "2.4 GHz",
        })

    return {
        "engine": engine,
        "iface": iface,
        "error": "",
        "ignored5Ghz": ignored_5ghz,
        "networks": networks,
    }


def scan_iw(iface: str, fresh: bool) -> dict | None:
    if not iface or not shutil.which("iw"):
        return None

    if fresh:
        rc, out, _ = run_cmd(["iw", "dev", iface, "scan"], timeout=15)
        if rc == 0 and out.strip():
            return parse_iw_output(out, iface, "iw")

    # Fallback to cached scan dump (often works without root)
    rc, out, _ = run_cmd(["iw", "dev", iface, "scan", "dump"], timeout=8)
    if rc == 0 and out.strip():
        return parse_iw_output(out, iface, "iw (dump)")

    return None


def unescape_nmcli_field(val: str) -> str:
    return val.replace("\\:", ":").replace("\\\\", "\\")


def split_nmcli_line(line: str) -> list[str]:
    fields = []
    cur = []
    escaped = False
    for ch in line:
        if escaped:
            cur.append("\\" + ch)
            escaped = False
        elif ch == "\\":
            escaped = True
        elif ch == ":":
            fields.append(unescape_nmcli_field("".join(cur)))
            cur = []
        else:
            cur.append(ch)
    fields.append(unescape_nmcli_field("".join(cur)))
    return fields


def scan_nmcli(iface: str, fresh: bool) -> dict | None:
    if not shutil.which("nmcli"):
        return None

    cmd = [
        "nmcli", "-t", "-f", "BSSID,SSID,CHAN,FREQ,SIGNAL,RATE,DEVICE",
        "dev", "wifi", "list",
        "--rescan", "yes" if fresh else "no",
    ]
    if iface:
        cmd.extend(["ifname", iface])

    rc, out, _ = run_cmd(cmd, timeout=15)
    if rc != 0:
        return None

    networks = []
    ignored_5ghz = 0
    detected_iface = iface or "Wi-Fi"

    for line in out.splitlines():
        if not line.strip():
            continue
        parts = split_nmcli_line(line)
        if len(parts) < 5:
            continue
        bssid = parts[0].strip().upper()
        if not re.match(r"^[0-9A-F]{2}(:[0-9A-F]{2}){5}$", bssid):
            continue
        ssid = parts[1].strip() or "<Red oculta>"
        ch = int(parts[2]) if parts[2].isdigit() else 0
        freq_m = re.search(r"(\d+)", parts[3])
        freq_mhz = int(freq_m.group(1)) if freq_m else ch24_to_freq(ch)
        if ch == 0 and freq_mhz:
            ch = freq_to_ch24(freq_mhz)

        if not (1 <= ch <= 14):
            if ch > 14 or freq_mhz > 2500:
                ignored_5ghz += 1
            continue

        pct = int(parts[4]) if parts[4].isdigit() else 40
        rssi = int(round((pct / 2.0) - 100))
        if len(parts) >= 7 and parts[6].strip():
            detected_iface = parts[6].strip()

        networks.append({
            "ssid": ssid,
            "bssid": bssid,
            "rssi": rssi,
            "linkQuality": pct,
            "channel": ch,
            "freqMhz": freq_mhz or ch24_to_freq(ch),
            "width": 20,
            "widthDetail": "20 MHz (?)",
            "qbss": None,
            "stations": None,
            "phy": "802.11",
            "band": "2.4 GHz",
        })

    if not iface and not networks and ignored_5ghz == 0:
        return None

    return {
        "engine": "nmcli (respaldo)",
        "iface": detected_iface,
        "error": "",
        "ignored5Ghz": ignored_5ghz,
        "networks": networks,
    }


def scan_iwlist(iface: str) -> dict | None:
    if not iface or not shutil.which("iwlist"):
        return None

    rc, out, _ = run_cmd(["iwlist", iface, "scan"], timeout=15)
    if rc != 0 or not out.strip():
        return None

    networks = []
    ignored_5ghz = 0
    cells = re.split(r"Cell\s+\d+\s+-\s+Address:\s*", out)
    for cell in cells[1:]:
        bssid_m = re.match(r"([0-9A-Fa-f:]{17})", cell)
        if not bssid_m:
            continue
        bssid = bssid_m.group(1).upper()

        ch_m = re.search(r"Channel:(\d+)", cell)
        freq_m = re.search(r"Frequency:(\d+(?:\.\d+)?)\s*GHz", cell)
        ch = int(ch_m.group(1)) if ch_m else 0
        freq_mhz = int(round(float(freq_m.group(1)) * 1000)) if freq_m else ch24_to_freq(ch)
        if ch == 0 and freq_mhz:
            ch = freq_to_ch24(freq_mhz)
        if not (1 <= ch <= 14):
            if ch > 14 or freq_mhz > 2500:
                ignored_5ghz += 1
            continue

        ssid_m = re.search(r'ESSID:"(.*?)"', cell)
        ssid = ssid_m.group(1).strip() if ssid_m else ""
        if not ssid:
            ssid = "<Red oculta>"

        sig_m = re.search(r"Signal level=(-?\d+)\s*dBm", cell)
        rssi = int(sig_m.group(1)) if sig_m else -80

        networks.append({
            "ssid": ssid,
            "bssid": bssid,
            "rssi": rssi,
            "linkQuality": rssi_to_quality(rssi),
            "channel": ch,
            "freqMhz": freq_mhz or ch24_to_freq(ch),
            "width": 20,
            "widthDetail": "20 MHz (?)",
            "qbss": None,
            "stations": None,
            "phy": "802.11",
            "band": "2.4 GHz",
        })

    return {
        "engine": "iwlist (respaldo)",
        "iface": iface,
        "error": "",
        "ignored5Ghz": ignored_5ghz,
        "networks": networks,
    }


def get_scan_payload(iface_arg: str = "", fresh: bool = True) -> dict:
    iface = detect_wifi_iface(iface_arg)
    data = scan_iw(iface, fresh) or scan_nmcli(iface, fresh) or scan_iwlist(iface)

    if data is None:
        if not iface:
            err = "No se detecto ningun adaptador Wi-Fi activo en este equipo Linux."
        else:
            err = (
                f"No se pudo escanear la interfaz '{iface}'. "
                "Instala 'iw' (con sudo/CAP_NET_ADMIN) o 'nmcli' (NetworkManager)."
            )
        data = {
            "engine": "ninguno",
            "iface": iface,
            "error": err,
            "ignored5Ghz": 0,
            "networks": [],
        }

    return {
        "timestamp": datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "hostname": socket.gethostname(),
        "engine": data["engine"],
        "iface": data["iface"],
        "error": data["error"],
        "ignored5Ghz": data["ignored5Ghz"],
        "networks": data["networks"],
    }


def serve_dashboard(port: int, iface_arg: str, no_browser: bool) -> None:
    html_path = Path(__file__).resolve().parent / "index.html"

    class Handler(http.server.BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            return

        def _send(self, code: int, content_type: str, body: bytes):
            self.send_response(code)
            self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            parsed = urllib.parse.urlparse(self.path)
            if parsed.path in ("/", "/index.html"):
                if not html_path.is_file():
                    self._send(404, "text/plain; charset=utf-8", b"index.html not found")
                    return
                self._send(200, "text/html; charset=utf-8", html_path.read_bytes())
            elif parsed.path == "/api/scan":
                qs = urllib.parse.parse_qs(parsed.query)
                fresh = qs.get("fresh", ["0"])[0] == "1"
                payload = get_scan_payload(iface_arg, fresh=fresh)
                body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
                self._send(200, "application/json; charset=utf-8", body)
            elif parsed.path == "/api/stop":
                self._send(200, "application/json; charset=utf-8", b'{"stopped":true}')
                threading.Thread(target=self.server.shutdown, daemon=True).start()
            else:
                self._send(404, "text/plain; charset=utf-8", b"Not Found")

    server = None
    bound_port = port
    for _ in range(10):
        try:
            server = http.server.ThreadingHTTPServer(("127.0.0.1", bound_port), Handler)
            break
        except OSError:
            bound_port += 1

    if server is None:
        print("Error: no se pudo abrir un puerto local TCP.", file=sys.stderr)
        sys.exit(1)

    url = f"http://127.0.0.1:{bound_port}/"
    print(f"NetworkWay (Linux) escuchando en {url} — Ctrl+C para detener.")
    if not no_browser:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


def main():
    parser = argparse.ArgumentParser(description="NetworkWay Wi-Fi 2.4 GHz scanner (Linux)")
    parser.add_argument("--once", action="store_true", help="Escanea una vez y devuelve JSON por stdout")
    parser.add_argument("--serve", action="store_true", help="Levanta el dashboard HTTP local")
    parser.add_argument("--port", type=int, default=18424, help="Puerto HTTP local (default: 18424)")
    parser.add_argument("--iface", default="", help="Interfaz Wi-Fi especifica (ej: wlan0)")
    parser.add_argument("--no-browser", action="store_true", help="No abrir navegador al usar --serve")
    args = parser.parse_args()

    if args.serve and not args.once:
        serve_dashboard(args.port, args.iface, args.no_browser)
    else:
        payload = get_scan_payload(args.iface, fresh=True)
        print(json.dumps(payload, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
