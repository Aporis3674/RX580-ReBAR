"""Print AMD 1002:67df BAR0 size using PCI sysfs metadata only."""
from pathlib import Path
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


def main():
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
