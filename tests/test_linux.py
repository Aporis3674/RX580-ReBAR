from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from tools.measure_linux import bar0_bytes, measurements


class Resources(unittest.TestCase):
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
