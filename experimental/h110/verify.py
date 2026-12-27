"""Build the experimental EFI and run the simulator in a temporary directory on Windows."""
import argparse
import shutil
import hashlib
from pathlib import Path
import subprocess
import sys
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zig", type=Path, help="Zig 0.14.1 executable")
    parser.add_argument("--stage", action="store_true", help="Create a local OFF bundle after verification")
    args = parser.parse_args()
    if sys.platform != "win32" or sys.maxsize < 2**32:
        sys.exit("Use 64-bit Windows Python.")
    zig = args.zig.resolve(strict=True)
    if subprocess.check_output([zig, "version"], text=True).strip() != "0.14.1":
        sys.exit("This reference build requires Zig 0.14.1.")
    src = Path(__file__).resolve().parent
    with tempfile.TemporaryDirectory() as tmp:
        def run(*cmd):
            subprocess.run(cmd, cwd=tmp, check=True)

        cc = [zig, "-cc1", "-triple", "x86_64-pc-windows-msvc", "-emit-obj",
              "-ffreestanding", "-O2", "-internal-isystem", zig.parent / "lib/include"]
        run(*cc, "-fno-builtin", "-Wall", "-Wextra", "-o", "base.obj", src / "src/h110.c")
        run(zig, "lld-link", "/subsystem:efi_application", "/entry:efi_main",
            "/nodefaultlib", "/machine:x64", "/timestamp:0", "/out:BOOTx64.efi", "base.obj")
        digest = hashlib.sha256((Path(tmp) / "BOOTx64.efi").read_bytes()).hexdigest()
        print("EFI SHA-256:", digest, flush=True)
        run(zig, "lld-link", "/lib", "/def:" + str(src / "msvcrt.def"),
            "/machine:x64", "/out:msvcrt.lib")
        run(*cc, "-fdeclspec", "-o", "test.obj", src / "tests/profile.c")
        run(zig, "lld-link", "/dll", "/noentry", "/machine:x64", "/nodefaultlib",
            "/out:sim.dll", "test.obj", "msvcrt.lib")
        for path in ["sim/usb/EFI/BOOT", "sim/esp/EFI/Microsoft/Boot"]:
            (Path(tmp) / path).mkdir(parents=True)
        run(sys.executable, "-I", "-c",
            "import ctypes, sys; sys.exit(ctypes.CDLL('./sim.dll').test())")
        if digest != "0e97e87cfe41d5ec90608528b9abee96c86ebdf80997b3fabe6b7e2655779dd1":
            sys.exit("EFI differs from the hardware-tested build. Check Zig version and source.")


        if args.stage:
            folder = src / "build" / "H110-USB"
            if folder.exists():
                sys.exit("Staging directory already exists. Move it before building again.")
            if digest.upper() not in (src / "ReBAR.bat").read_text():
                sys.exit("The switch does not recognize this build.")
            boot = folder / "EFI" / "BOOT"
            boot.mkdir(parents=True)
            shutil.copyfile(Path(tmp) / "BOOTx64.efi", boot / "BOOTx64.efi")
            for name in ("ReBAR.bat", "LICENSE", "README.md"):
                shutil.copyfile(src / name, folder / name)
            (folder / "RB8.OFF").write_bytes(b"H110-RX580-AUTO-8192-V1")
            print("Local staging directory (OFF):", folder)


if __name__ == "__main__":
    main()
