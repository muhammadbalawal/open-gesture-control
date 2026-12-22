# /// script
# requires-python = ">=3.11"
# dependencies = ["pyserial>=3.5"]
# ///
"""Shows what the board sees, live, at http://127.0.0.1:8766.

    uv run tools/monitor.py                     finds the board by itself
    uv run tools/monitor.py --record hand.jsonl also saves every event to a file

Stop it before uploading firmware. Only one program can hold the serial port.
"""

import argparse
import json
import queue
import threading
import time
from collections.abc import Iterator
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import serial
from serial.tools import list_ports

PAGE = Path(__file__).with_name("monitor.html")
ESPRESSIF_USB_VENDOR = 0x303A
RETRY_SECONDS = 1.5


class Listeners:
    """Hands every event to every open page."""

    def __init__(self) -> None:
        self._queues: set[queue.Queue[dict]] = set()
        self._lock = threading.Lock()

    def publish(self, event: dict) -> None:
        with self._lock:
            for listener in self._queues:
                listener.put(event)

    def subscribe(self) -> Iterator[dict]:
        listener: queue.Queue[dict] = queue.Queue()
        with self._lock:
            self._queues.add(listener)
        try:
            while True:
                yield listener.get()
        finally:
            with self._lock:
                self._queues.discard(listener)


def find_board() -> str | None:
    return next((p.device for p in list_ports.comports() if p.vid == ESPRESSIF_USB_VENDOR), None)


def read_events(port: str) -> Iterator[dict]:
    with serial.Serial(port, 115200, timeout=1) as board:
        while True:
            line = board.readline()
            try:
                event = json.loads(line)
            except ValueError:
                continue
            if isinstance(event, dict):
                yield event


def follow_board(listeners: Listeners, recording: Path | None) -> None:
    while True:
        port = find_board()
        if port:
            try:
                for event in read_events(port):
                    listeners.publish(event)
                    if recording:
                        with recording.open("a") as file:
                            file.write(json.dumps(event) + "\n")
            except serial.SerialException:
                pass
        listeners.publish({"event": "unplugged"})
        time.sleep(RETRY_SECONDS)


def handler_for(listeners: Listeners) -> type[BaseHTTPRequestHandler]:
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            if self.path == "/":
                self.send_page()
            elif self.path == "/events":
                self.send_events()
            else:
                self.send_error(404)

        def send_page(self) -> None:
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(PAGE.read_bytes())

        def send_events(self) -> None:
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.end_headers()
            try:
                for event in listeners.subscribe():
                    self.wfile.write(f"data: {json.dumps(event)}\n\n".encode())
                    self.wfile.flush()
            except ConnectionError:
                pass

        def log_message(self, *_: object) -> None:
            pass

    return Handler


def main() -> None:
    parser = argparse.ArgumentParser(description="Live view of the Open Gesture Control board.")
    parser.add_argument("--record", type=Path, help="append every event to this file")
    parser.add_argument("--http-port", type=int, default=8766)
    options = parser.parse_args()

    listeners = Listeners()
    threading.Thread(target=follow_board, args=(listeners, options.record), daemon=True).start()
    server = ThreadingHTTPServer(("127.0.0.1", options.http_port), handler_for(listeners))
    server.daemon_threads = True
    print(f"http://127.0.0.1:{options.http_port}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
