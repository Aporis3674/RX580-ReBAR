"""Print AMD 1002:67df BAR0 size using PCI sysfs metadata only."""
from pathlib import Path
import argparse
import platform
import sys


def bar0_bytes(resource):
    lines = resource.splitlines()
    if not lines or len(lines[0].split()) != 3:
        raise ValueError("Invalid BAR0 descriptor")
    start, end, flags = (int(field, 16) for field in lines[0].split())
    if not flags & 0x200 or start <= 0 or end < start:
        raise ValueError("BAR0 is not assigned or addresses are hidden")
    size = end - start + 1
    if size < 1048576 or size & (size - 1):
        raise ValueError("Unexpected BAR0 size")
    return size


def measurements(root):
    for device in sorted(root.iterdir()):
        try:
            if (device / "vendor").read_text().strip().lower() != "0x1002":
                continue
            if (device / "device").read_text().strip().lower() != "0x67df":
                continue
            if int((device / "class").read_text().strip(), 16) >> 16 != 3:
                continue
            size = bar0_bytes((device / "resource").read_text())
            driver = device / "driver"
            name = driver.resolve().name if driver.exists() else "unbound"
            yield device.name, size // 1048576, name
        except FileNotFoundError:
            continue  # Device removed during enumeration.


def system_report(root):
    def field(path, prefix=None):
        try:
            for line in (root / path).read_text(errors="replace").splitlines():
                if prefix and line.partition(":")[0].strip() != prefix:
                    continue
                value = line.partition(":")[2] if prefix else line
                return value.strip() or "unknown"
        except OSError:
            pass
        return "unknown"

    board = "sys/class/dmi/id/"
    yield "Board: " + " ".join(field(board + key) for key in ("board_vendor", "board_name", "board_version"))
    yield "BIOS: " + field(board + "bios_version")
    yield "CPU: " + field("proc/cpuinfo", "model name")
    yield "OS: Linux " + platform.release()
    try:
        rows = list(measurements(root / "sys/bus/pci/devices"))
    except (OSError, ValueError):
        rows = []
    if not rows:
        yield "GPU measurement unavailable. Add GPU, driver status and range manually if known."
    for _, mib, driver in rows:
        yield f"GPU: AMD 1002:67DF | Driver: {driver} | BAR0: {mib} MiB"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", action="store_true", help="Print a short compatibility report")
    if parser.parse_args().report:
        if sys.platform != "linux":
            sys.exit("Run this report on Linux.")
        print(*system_report(Path("/")), sep="\n")
        return
    try:
        rows = list(measurements(Path("/sys/bus/pci/devices")))
    except (OSError, ValueError) as error:
        sys.exit(f"Could not read PCI resources: {error}")
    if not rows:
        sys.exit("No matching AMD 1002:67DF display adapter found.")
    for slot, mib, driver in rows:
        print(f"{slot}  AMD 1002:67DF  BAR0 {mib} MiB  driver {driver}")


if __name__ == "__main__":
    main()
