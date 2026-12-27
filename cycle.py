"""Switch OOS -> Lab -> OOS repeatedly. The settings must agree and acquisition must run again."""
import os
import re
import socket
import subprocess
import sys
import time

QUERIES = [
    ":TIMebase:MAIN:SCALe?", ":TIMebase:MAIN:OFFSet?", ":ACQuire:TYPE?", ":ACQuire:MDEPth?",
    ":TRIGger:MODE?", ":TRIGger:SWEep?", ":TRIGger:EDGE:SOURce?", ":TRIGger:EDGE:SLOPe?", ":TRIGger:EDGE:LEVel?",
] + [f":CHANnel{c}:{q}?" for c in range(1, 5)
     for q in ("DISPlay", "SCALe", "OFFSet", "PROBe", "COUPling", "BWLimit", "INVert")]


def ask(queries):
    with socket.create_connection((os.environ["OOS_HOST"], 5555), timeout=5) as con:
        with con.makefile("rwb") as stream:
            answers = {}
            for query in queries:
                stream.write(query.encode() + b"\n")
                stream.flush()
                answers[query] = stream.readline().decode().strip()
                if not answers[query]:
                    raise OSError(f"no answer to {query}")
            return answers


def records():
    return int(re.search(r"\brecords (\d+)", ask([":SYSTem:STATe?"])[":SYSTem:STATe?"])[1])


def acquiring(limit=40):
    """Seconds until the record count rises."""
    begin = time.monotonic()
    while time.monotonic() - begin < limit:
        try:
            first = records()
            time.sleep(1)
            if records() > first:
                return time.monotonic() - begin
        except (OSError, TypeError):
            time.sleep(0.5)
    raise SystemExit("OOS does not acquire (is it in STOP or waiting for a trigger?)")


def main():
    lab, rounds = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 3
    acquiring()
    before = ask(QUERIES)
    for turn in range(1, rounds + 1):
        subprocess.run([lab, "start"], check=True)
        subprocess.run([lab, "stop"], check=True)
        back = acquiring()
        after = ask(QUERIES)
        changed = [f"{q} {before[q]} -> {after[q]}" for q in QUERIES if before[q] != after[q]]
        if changed:
            raise SystemExit("Settings changed:\n" + "\n".join(changed))
        print(f"Cycle {turn}/{rounds}: {len(QUERIES)} settings equal, acquiring {back:.0f} s after the return", flush=True)


main()
