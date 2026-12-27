from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from tools.measure_linux import bar0_bytes, measurements, system_report


class Resources(unittest.TestCase):
    def test_report(self):
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            self.assertIn("unavailable", list(system_report(root))[-1])
            board = root / "sys/class/dmi/id"
            board.mkdir(parents=True)
            (board / "board_name").write_text("Example Board")
            (board / "board_serial").write_text("PRIVATE")
            (root / "proc").mkdir()
            (root / "proc/cpuinfo").write_text("model name : CPU X\nSerial : PRIVATE")
            gpu = root / "sys/bus/pci/devices/PRIVATE"
            gpu.mkdir(parents=True)
            for name, value in {"vendor":"0x1002", "device":"0x67df", "class":"0x030000",
                                "resource":"e0000000 efffffff 200"}.items():
                (gpu / name).write_text(value)
            report = "\n".join(system_report(root))
            for value in ("Example Board", "CPU X", "256 MiB", "unbound"):
                self.assertIn(value, report)
            self.assertNotIn("PRIVATE", report)

    def test_sizes(self):
        for mib in (256, 512, 2048, 4096, 8192):
            with self.subTest(mib=mib):
                start = 0x2000000000
                end = start + (mib << 20) - 1
                self.assertEqual(bar0_bytes(f"{start:x} {end:x} 14220"), mib << 20)

    def test_invalid(self):
        for raw in ("", "0 0 200", "1 0 200", "100000 1fffff 100", "zz 0 0", "1 123456 200"):
            with self.subTest(raw=raw), self.assertRaises(ValueError):
                bar0_bytes(raw)

    def test_filter(self):
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name, vendor, device, kind in [
                ("gpu", "1002", "67df", "030000"),
                ("audio", "1002", "67df", "040300"),
                ("other", "1002", "ffff", "030000"),
                ("intel", "8086", "67df", "030000"),
            ]:
                folder = root / name
                folder.mkdir()
                for key, value in [("vendor", vendor), ("device", device), ("class", kind)]:
                    (folder / key).write_text("0x" + value)
                (folder / "resource").write_text("e0000000 efffffff 200\nf0000000 f01fffff 200")
            self.assertEqual(list(measurements(root)), [("gpu", 256, "unbound")])
