#!/usr/bin/env python3

import argparse
import os
import signal
import subprocess
import sys
import threading


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--log", required=True)
    parser.add_argument("xcodebuild_args", nargs=argparse.REMAINDER)
    args = parser.parse_args()

    command = ["xcodebuild", *args.xcodebuild_args]
    summary = ""
    interrupt_timer: threading.Timer | None = None
    process = subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
        start_new_session=True,
    )
    assert process.stdout is not None

    def force_hung_runner() -> None:
        if process.poll() is None:
            print(
                "xcodebuild ignored SIGTERM after XCTest completion; killing the hung runner.",
                flush=True,
            )
            os.killpg(process.pid, signal.SIGKILL)

    def terminate_hung_runner() -> None:
        if process.poll() is None:
            print(
                "XCTest completed but xcodebuild did not exit; interrupting finalization watchdog.",
                flush=True,
            )
            os.killpg(process.pid, signal.SIGINT)
            force_timer = threading.Timer(10, force_hung_runner)
            force_timer.daemon = True
            force_timer.start()

    def escalate_hung_runner() -> None:
        if process.poll() is None:
            print(
                "xcodebuild ignored SIGINT after XCTest completion; terminating the runner.",
                flush=True,
            )
            os.killpg(process.pid, signal.SIGTERM)
            force_timer = threading.Timer(10, force_hung_runner)
            force_timer.daemon = True
            force_timer.start()

    with open(args.log, "w", encoding="utf-8") as log:
        for line in process.stdout:
            sys.stdout.write(line)
            sys.stdout.flush()
            log.write(line)
            log.flush()
            is_root_summary = (
                "Test Suite 'All tests' " in line
                or "Test Suite 'Selected tests' " in line
            ) and (" passed at " in line or " failed at " in line)
            if is_root_summary:
                summary = line.strip()
                interrupt_timer = threading.Timer(10, terminate_hung_runner)
                interrupt_timer.daemon = True
                interrupt_timer.start()
                escalation_timer = threading.Timer(20, escalate_hung_runner)
                escalation_timer.daemon = True
                escalation_timer.start()
                force_timer = threading.Timer(30, force_hung_runner)
                force_timer.daemon = True
                force_timer.start()

    return_code = process.wait()
    if interrupt_timer is not None:
        interrupt_timer.cancel()
        escalation_timer.cancel()
        force_timer.cancel()

    if " failed at " in summary:
        return 1
    if " passed at " in summary:
        return 0
    return return_code


if __name__ == "__main__":
    raise SystemExit(main())
