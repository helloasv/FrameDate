"""Select a matched pair on the same iOS runtime, without guessing device IDs."""
import json
import os
import subprocess
import sys

devices = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "--json"]))["devices"]
runtimes = sorted((key for key in devices if ".SimRuntime.iOS-" in key),
                  key=lambda key: tuple(map(int, key.split("iOS-")[1].split("-"))), reverse=True)
for key in runtimes:
    names = {item["name"]: item["udid"] for item in devices[key] if item["isAvailable"]}
    for generation in (17, 16):
        pair = [f"iPhone {generation}", f"iPhone {generation} Pro Max"]
        if all(phone in names for phone in pair):
            phone = pair[os.environ["FD_KIND"] == "max"]
            print(phone, key, flush=True)
            with open(os.environ["GITHUB_ENV"], "a") as env:
                print(f"DEVICE={names[phone]}\nMODEL={phone}\nRUNTIME={key}", file=env)
            subprocess.run(["xcrun", "simctl", "boot", names[phone]], check=True)
            sys.exit(0)
sys.exit("No matched iPhone 17 or 16 simulator pair installed")
