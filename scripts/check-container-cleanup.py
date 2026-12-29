#!/usr/bin/env python3
"""Exercise real Docker resource cleanup after application failure and TERM."""

import os
from pathlib import Path
import re
import signal
import subprocess
import tempfile
import time


SCRIPT = Path(__file__).with_name("verify-container.sh")
LABEL = "io.github.hyunolike.modulith-smoke"


def docker(*args):
    return subprocess.check_output(["docker", *args], text=True, timeout=15).strip()


def check_case(interrupt):
    # PostgreSQL used as the app exits without POSTGRES_PASSWORD. It cannot
    # accidentally satisfy the health/API checks of a successful smoke run.
    with tempfile.NamedTemporaryFile(mode="w+") as log:
        process = subprocess.Popen(
            [str(SCRIPT), "postgres:17"], stdout=log, stderr=log, start_new_session=True
        )

        def output():
            return Path(log.name).read_text()

        def run_id():
            match = re.search(r"^Smoke run: (modulith-smoke\.[A-Za-z0-9]+)$", output(), re.M)
            return match.group(1) if match else None

        try:
            if interrupt:
                deadline = time.monotonic() + 90
                while True:
                    identifier = run_id()
                    if identifier and docker("ps", "-aq", "--filter", f"label={LABEL}={identifier}"):
                        process.send_signal(signal.SIGTERM)
                        break
                    if process.poll() is not None:
                        raise AssertionError("Smoke exited before the interruption checkpoint")
                    if time.monotonic() >= deadline:
                        raise TimeoutError("No smoke container appeared within 90 seconds")
                    time.sleep(0.1)

            code = process.wait(timeout=120)
            identifier = run_id()
            assert identifier, "Smoke did not report its run identifier"
            if interrupt:
                assert code == 143, f"Expected TERM exit 143, got {code}"
            else:
                assert code != 0, "Non-application image unexpectedly passed"
                assert "Container stopped:" in output(), "Expected stopped-application failure"
            selector = f"label={LABEL}={identifier}"
            assert not docker("ps", "-aq", "--filter", selector), "Smoke containers remain"
            assert not docker("network", "ls", "-q", "--filter", selector), "Smoke network remains"
        except BaseException:
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=30)
                except subprocess.TimeoutExpired:
                    os.killpg(process.pid, signal.SIGKILL)
                    process.wait(timeout=10)
            print(output(), flush=True)
            raise
    print(f"Cleanup check passed: {'TERM' if interrupt else 'application failure'}", flush=True)


if __name__ == "__main__":
    check_case(interrupt=False)
    check_case(interrupt=True)
