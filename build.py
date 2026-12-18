#!/usr/bin/env python3
"""
Build script for RogClash (Koolshare rogsoft Clash/Mihomo plugin).
Generates dist/rogclash_lite.tar.gz and/or dist/rogclash_full.tar.gz.
"""

import argparse
import gzip
import hashlib
import io
import os
import shutil
import tarfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SRC_DIR = ROOT / "rogclash"
CACHE_DIR = ROOT / "cache"
DIST_DIR = ROOT / "dist"

TEXT_EXTENSIONS = {".sh", ".asp", ".valid", ".txt", ".md", ".css", ".js", ".html"}
TEXT_FILENAMES = {"version", ".valid"}
EXEC_FILENAMES = {"install.sh", "uninstall.sh", "mihomo"}


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def resolve_latest_tag(repo: str) -> str:
    url = f"https://github.com/{repo}/releases/latest"
    opener = urllib.request.build_opener(NoRedirect)
    req = urllib.request.Request(url, headers={"User-Agent": "rogclash-builder/1.0"})
    try:
        opener.open(req, timeout=20)
    except urllib.error.HTTPError as e:
        if e.code in (301, 302, 303, 307, 308):
            loc = e.headers.get("Location", "")
            return loc.rstrip("/").split("/")[-1]
        raise
    raise RuntimeError(f"Could not resolve latest release tag for {repo}")


def download_file(url: str, dest: Path) -> Path:
    if dest.exists() and dest.stat().st_size > 0:
        print(f"  [cache] {dest.name} ({dest.stat().st_size / 1024 / 1024:.2f} MiB)")
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    print(f"  [fetch] {url}")
    req = urllib.request.Request(url, headers={"User-Agent": "rogclash-builder/1.0"})
    tmp = dest.with_suffix(dest.suffix + ".part")
    with urllib.request.urlopen(req, timeout=120) as resp, open(tmp, "wb") as out:
        shutil.copyfileobj(resp, out)
    tmp.replace(dest)
    print(f"  [saved] {dest.name} ({dest.stat().st_size / 1024 / 1024:.2f} MiB)")
    return dest


def fetch_full_assets() -> tuple[Path, Path, Path]:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)

    mihomo_tag = resolve_latest_tag("MetaCubeX/mihomo")
    print(f"Mihomo latest tag: {mihomo_tag}")
    mihomo_gz = CACHE_DIR / f"mihomo-linux-arm64-{mihomo_tag}.gz"
    download_file(
        f"https://github.com/MetaCubeX/mihomo/releases/download/{mihomo_tag}/mihomo-linux-arm64-{mihomo_tag}.gz",
        mihomo_gz,
    )

    mcxd_tag = resolve_latest_tag("MetaCubeX/metacubexd")
    print(f"MetaCubeXD latest tag: {mcxd_tag}")
    mcxd_tgz = CACHE_DIR / f"metacubexd-{mcxd_tag}.tgz"
    download_file(
        f"https://github.com/MetaCubeX/metacubexd/releases/download/{mcxd_tag}/compressed-dist.tgz",
        mcxd_tgz,
    )

    mmdb = CACHE_DIR / "Country-only-cn-private.mmdb"
    download_file(
        "https://github.com/Loyalsoldier/geoip/releases/latest/download/Country-only-cn-private.mmdb",
        mmdb,
    )

    return mihomo_gz, mcxd_tgz, mmdb


def is_text_file(path: Path) -> bool:
    return path.suffix.lower() in TEXT_EXTENSIONS or path.name in TEXT_FILENAMES


def is_exec_file(rel: Path) -> bool:
    return (
        rel.name in EXEC_FILENAMES
        or rel.suffix == ".sh"
        or (len(rel.parts) >= 2 and rel.parts[1] == "bin")
    )


def build_tarball(mode: str) -> Path:
    DIST_DIR.mkdir(parents=True, exist_ok=True)
    stage_root = CACHE_DIR / f"_stage_{mode}"
    if stage_root.exists():
        shutil.rmtree(stage_root)
    stage_plugin = stage_root / "rogclash"
    shutil.copytree(SRC_DIR, stage_plugin)

    if mode == "full":
        mihomo_gz, mcxd_tgz, mmdb = fetch_full_assets()
        (stage_plugin / "bin").mkdir(parents=True, exist_ok=True)
        shutil.copy2(mihomo_gz, stage_plugin / "bin" / "mihomo.gz")

        (stage_plugin / "data").mkdir(parents=True, exist_ok=True)
        shutil.copy2(mmdb, stage_plugin / "data" / "country.mmdb")

        shutil.copy2(mcxd_tgz, stage_plugin / "res" / "rogclash_ui.tgz")

    out_path = DIST_DIR / f"rogclash_{mode}.tar.gz"
    uncompressed_bytes = 0

    with tarfile.open(out_path, "w:gz", format=tarfile.GNU_FORMAT) as tf:
        for path in sorted(stage_plugin.rglob("*")):
            rel = path.relative_to(stage_root)
            arcname = rel.as_posix()
            ti = tarfile.TarInfo(name=arcname)
            ti.uid = 0
            ti.gid = 0
            ti.uname = "root"
            ti.gname = "root"
            if path.is_dir():
                ti.type = tarfile.DIRTYPE
                ti.mode = 0o755
                tf.addfile(ti)
            else:
                data = path.read_bytes()
                if is_text_file(path):
                    data = data.replace(b"\r\n", b"\n")
                ti.size = len(data)
                ti.mode = 0o755 if is_exec_file(rel) else 0o644
                uncompressed_bytes += len(data)
                tf.addfile(ti, io.BytesIO(data))

    shutil.rmtree(stage_root, ignore_errors=True)
    gz_size = out_path.stat().st_size
    print(
        f"[OK] {out_path.name}: {gz_size / 1024 / 1024:.2f} MiB "
        f"(uncompressed ~{uncompressed_bytes / 1024 / 1024:.2f} MiB)"
    )
    return out_path


def write_checksums(files: list[Path]) -> None:
    lines = []
    for f in files:
        data = f.read_bytes()
        md5 = hashlib.md5(data).hexdigest()
        sha256 = hashlib.sha256(data).hexdigest()
        lines.append(f"{f.name}  MD5={md5}  SHA256={sha256}")
    (DIST_DIR / "CHECKSUMS.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build RogClash offline packages")
    parser.add_argument("--mode", choices=["lite", "full", "all"], default="all")
    args = parser.parse_args()

    built = []
    if args.mode in ("lite", "all"):
        built.append(build_tarball("lite"))
    if args.mode in ("full", "all"):
        built.append(build_tarball("full"))
    write_checksums(built)


if __name__ == "__main__":
    main()
