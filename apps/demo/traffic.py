#!/usr/bin/env python3
"""Low-rate traffic generator for the local demo services."""

import json
import os
import time
from urllib.error import HTTPError, URLError
from urllib.request import urlopen


targets = [target.strip() for target in os.environ.get("TARGETS", "http://frontend:8000/,http://checkout-api:8000/api/checkout,http://order-api:8000/api/orders").split(",") if target.strip()]
interval = max(2.0, float(os.environ.get("TRAFFIC_INTERVAL_SECONDS", "10")))

while True:
    for target in targets:
        started = time.monotonic()
        status = 0
        try:
            with urlopen(target, timeout=2) as response:
                status = response.status
                response.read(128)
        except HTTPError as error:
            status = error.code
        except (URLError, TimeoutError, OSError):
            status = 0
        print(json.dumps({"level": "info" if 200 <= status < 400 else "error", "message": "traffic_request", "target": target, "status": status, "duration_ms": round((time.monotonic() - started) * 1000, 3)}), flush=True)
    time.sleep(interval)
