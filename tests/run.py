"""Run the loot tests on the public GrindTurning package in a temporary profile."""
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from xml.etree import ElementTree
from zipfile import ZipFile


def main(archive, core=None):
    with ZipFile(archive) as package:
        root = ElementTree.fromstring(package.read("GrindTurning.xml"))
        script = root.findtext(".//Script/script")
        if not script:
            raise ValueError("Missing GrindTurning script")
    if core:
        with ZipFile(core) as package:
            shared = ElementTree.fromstring(package.read("DragonGateCore.xml")).findtext(".//Script/script")
            script = "(function()\n" + shared + "\nend)()\n" + script
    with TemporaryDirectory() as profile:
        runtime = Path(profile) / "GrindTurning.lua"
        runtime.write_text(script, encoding="utf-8")
        (Path(profile) / "DragonGateCombat" / "GrindTurning").mkdir(parents=True)
        subprocess.run([os.environ.get("LUA", "lua"), Path(__file__).with_name("loot.lua"),
                        runtime, profile], check=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
