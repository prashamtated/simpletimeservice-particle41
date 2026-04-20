"""SimpleTimeService — a minimal web service that reports the current time and
the visitor's IP address.

Endpoints
---------
GET /          -> {"timestamp": "<ISO-8601 UTC>", "ip": "<visitor IP>"}
GET /health    -> {"status": "ok"}   (used by ALB / container healthcheck)
"""

from __future__ import annotations

import logging
import os
from datetime import datetime, timezone

from flask import Flask, jsonify, request

app = Flask(__name__)

logging.basicConfig(
    level=os.environ.get("LOG_LEVEL", "INFO"),
    format="%(asctime)s %(levelname)s %(name)s - %(message)s",
)
log = logging.getLogger("simpletimeservice")


def _visitor_ip() -> str:
    """Resolve the real client IP.

    When running behind an AWS ALB (or any reverse proxy) the client IP is the
    left-most entry of the ``X-Forwarded-For`` header. Fall back to the raw
    socket address when the header is missing (e.g. local docker run).
    """
    forwarded = request.headers.get("X-Forwarded-For", "")
    if forwarded:
        return forwarded.split(",")[0].strip()
    return request.remote_addr or "unknown"


@app.route("/", methods=["GET"])
def index():
    payload = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "ip": _visitor_ip(),
    }
    log.info("served / -> %s", payload)
    return jsonify(payload), 200


@app.route("/health", methods=["GET"])
def health():
    return jsonify({"status": "ok"}), 200


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8080"))
    app.run(host="0.0.0.0", port=port)
