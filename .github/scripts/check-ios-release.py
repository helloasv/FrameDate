"""Reject simulator fixture symbols, launch options and sample data in device executables."""
from pathlib import Path
import sys

binary = Path(sys.argv[1])
data = binary.read_bytes()
if not data:
    sys.exit(f"Empty executable {binary.name}")
signatures = ["CaptureFixture", "CaptureWidgetsView", "-FrameDateWidgets", "-FrameDateDaily", "-FrameDateDetail", "start-reveal",
              "00000000-0000-0000-0000-000000000001", "去海边看日出", "Capture build requires the bundled"]
found = [value for value in signatures if any(value.encode(encoding) in data for encoding in ("utf-8", "utf-16-le"))]
if found:
    sys.exit(f"Simulator-only content in {binary.name}: {found}")
print(f"{binary.name}: no capture markers found ({len(data)} bytes)")
