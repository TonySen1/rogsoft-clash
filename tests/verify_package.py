#!/usr/bin/env python3
"""
Verification suite for RogClash packages (lite & full).
Checks koolshare/rogsoft ks_tar_install.sh compliance, ELF64 aarch64 header,
BusyBox ash pitfalls, ASP/JS syntax, and Smart Override YAML generation.
"""

import re
import shutil
import struct
import subprocess
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIST_DIR = ROOT / "dist"


def assert_true(cond: bool, msg: str) -> None:
    if not cond:
        raise AssertionError(msg)


def verify_tarball(tar_path: Path, is_full: bool) -> None:
    print(f"=== Verifying {tar_path.name} ===")
    assert_true(tar_path.exists(), f"Missing tarball: {tar_path}")

    with tarfile.open(tar_path, "r:gz") as tf:
        members = {m.name: m for m in tf.getmembers()}

        # 1. Top-level directory & NAME_PREFIX compatibility
        for name in members:
            assert_true(
                name == "rogclash" or name.startswith("rogclash/"),
                f"Unexpected archive path outside rogclash/: {name}",
            )

        # 2. Required koolshare/rogsoft files
        required = [
            "rogclash/.valid",
            "rogclash/version",
            "rogclash/install.sh",
            "rogclash/uninstall.sh",
            "rogclash/webs/Module_rogclash.asp",
            "rogclash/res/icon-rogclash.png",
            "rogclash/scripts/rogclash_config.sh",
            "rogclash/scripts/rogclash_core.sh",
            "rogclash/scripts/rogclash_tproxy.sh",
            "rogclash/scripts/rogclash_dns.sh",
            "rogclash/scripts/rogclash_selected.sh",
            "rogclash/scripts/rogclash_sub.sh",
            "rogclash/scripts/rogclash_update.sh",
            "rogclash/scripts/rogclash_status.sh",
            "rogclash/scripts/rogclash_check_update.sh",
        ]
        for req in required:
            assert_true(req in members, f"Missing required entry: {req}")

        # 3. .valid must contain hnd
        valid_txt = tf.extractfile(members["rogclash/.valid"]).read().decode("utf-8").strip()
        assert_true("hnd" in valid_txt.split(), f".valid must contain 'hnd', got: {valid_txt!r}")

        # 4. install.sh must NOT contain detect_package or ks_tar_install (ks_tar_install.sh step 12)
        inst_bytes = tf.extractfile(members["rogclash/install.sh"]).read()
        inst_txt = inst_bytes.decode("utf-8")
        assert_true("detect_package" not in inst_txt, "install.sh contains forbidden 'detect_package'")
        assert_true("ks_tar_install" not in inst_txt, "install.sh contains forbidden 'ks_tar_install'")
        assert_true((members["rogclash/install.sh"].mode & 0o111) != 0, "install.sh must be executable")

        # 5. All .sh files: LF only, executable, no bashisms
        for name, m in members.items():
            if name.endswith(".sh"):
                assert_true((m.mode & 0o111) != 0, f"Script not executable: {name}")
                raw = tf.extractfile(m).read()
                assert_true(b"\r\n" not in raw, f"CRLF found in {name}")
                txt = raw.decode("utf-8")
                assert_true(not txt.startswith("#!/bin/bash"), f"Use #!/bin/sh instead of bash in {name}")
                assert_true("[[" not in txt, f"Bashism '[[' found in {name}")

        # 6. ASP check: LF only, balanced <script>, JS syntax check if node available
        asp_raw = tf.extractfile(members["rogclash/webs/Module_rogclash.asp"]).read()
        assert_true(b"\r\n" not in asp_raw, "CRLF found in Module_rogclash.asp")
        asp_txt = asp_raw.decode("utf-8")
        assert_true("/* W3C rogcss */" in asp_txt, "Missing /* W3C rogcss */ marker in ASP")
        assert_true("/* W3C asuscss */" in asp_txt, "Missing /* W3C asuscss */ marker in ASP")
        assert_true(asp_txt.count("<script") == asp_txt.count("</script>"), "Unbalanced <script> tags in ASP")

        node = shutil.which("node")
        if node:
            import tempfile
            scripts = re.findall(r"<script[^>]*>(.*?)</script>", asp_txt, flags=re.S)
            inline_js = "\n".join(s for s in scripts if s.strip())
            with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False, encoding="utf-8") as tf_js:
                tf_js.write(inline_js)
                js_path = tf_js.name
            try:
                proc = subprocess.run([node, "--check", js_path], capture_output=True, text=True)
                assert_true(proc.returncode == 0, f"JS syntax error in ASP:\n{proc.stderr}")
            finally:
                Path(js_path).unlink(missing_ok=True)
            print("  [PASS] ASP inline JS syntax verified with node --check")

        # 7. Full package binary & asset checks
        if is_full:
            import gzip
            assert_true("rogclash/bin/mihomo.gz" in members, "Missing bin/mihomo.gz in full package")
            m_gz = members["rogclash/bin/mihomo.gz"]
            with gzip.GzipFile(fileobj=tf.extractfile(m_gz)) as gf:
                hdr = gf.read(24)
            # ELF64 little-endian EM_AARCH64 (e_machine == 183)
            assert_true(hdr[:4] == b"\x7fELF", "mihomo.gz is not a valid ELF binary")
            assert_true(hdr[4] == 2 and hdr[5] == 1, "mihomo.gz is not 64-bit little-endian ELF")
            e_machine = struct.unpack("<H", hdr[18:20])[0]
            assert_true(e_machine == 183, f"mihomo.gz e_machine={e_machine}, expected 183 (aarch64)")
            print(f"  [PASS] bin/mihomo.gz ELF64 aarch64 verified ({m_gz.size / 1024 / 1024:.2f} MiB compressed)")

            assert_true("rogclash/res/rogclash_ui.tgz" in members, "Missing MetaCubeXD rogclash_ui.tgz")
            with tarfile.open(fileobj=tf.extractfile(members["rogclash/res/rogclash_ui.tgz"]), mode="r:gz") as ui_tf:
                ui_names = ui_tf.getnames()
                assert_true(any(n.endswith("index.html") for n in ui_names), "index.html missing in rogclash_ui.tgz")
            assert_true("rogclash/data/country.mmdb" in members, "Missing data/country.mmdb")
            assert_true(members["rogclash/data/country.mmdb"].size > 1024 * 100, "country.mmdb looks too small")
            print("  [PASS] MetaCubeXD UI (rogclash_ui.tgz) and country.mmdb verified")

    print(f"  [PASS] {tar_path.name} passed all checks!\n")


def test_smart_override_awk() -> None:
    awk = shutil.which("awk")
    if not awk:
        print("[SKIP] awk not found in PATH for Smart Override test")
        return
    print("=== Testing Smart Override awk logic ===")
    sample_yaml = """port: 7890
socks-port: 7891
allow-lan: false
mode: Rule
dns:
  enable: true
  nameserver:
    - 114.114.114.114
proxies:
  - { name: "HK-01", type: ss, server: 1.2.3.4, port: 443 }
proxy-groups:
  - { name: "PROXY", type: select, proxies: ["HK-01"] }
rules:
  - MATCH,PROXY
"""
    awk_prog = r"""
    BEGIN { skip = 0 }
    {
        sub(/\r$/, "")
        if ($0 ~ /^[a-zA-Z0-9_-]+:/) {
            key = $0
            sub(/:.*/, "", key)
            if (key == "port" || key == "socks-port" || key == "redir-port" || key == "tproxy-port" ||
                key == "mixed-port" || key == "allow-lan" || key == "bind-address" || key == "mode" ||
                key == "log-level" || key == "ipv6" || key == "external-controller" || key == "external-ui" ||
                key == "secret" || key == "routing-mark" || key == "interface-name" ||
                key == "dns" || key == "tun" || key == "profile") {
                skip = 1; next
            } else { skip = 0 }
        }
        if (skip == 1) {
            if ($0 ~ /^[ \t]/ || $0 ~ /^[ \t]*$/ || $0 ~ /^[ \t]*#/) { next } else { skip = 0 }
        }
        print $0
    }
    """
    proc = subprocess.run([awk, awk_prog], input=sample_yaml, text=True, capture_output=True)
    assert_true(proc.returncode == 0, f"awk failed: {proc.stderr}")
    out = proc.stdout
    assert_true("port: 7890" not in out and "114.114.114.114" not in out, "Conflicting keys not stripped")
    assert_true("proxies:" in out and "HK-01" in out and "MATCH,PROXY" in out, "Proxies/rules lost during strip")
    print("  [PASS] Smart Override awk logic verified!\n")


def main() -> None:
    verify_tarball(DIST_DIR / "rogclash_lite.tar.gz", is_full=False)
    verify_tarball(DIST_DIR / "rogclash_full.tar.gz", is_full=True)
    test_smart_override_awk()
    print("ALL VERIFICATION CHECKS PASSED.")


if __name__ == "__main__":
    main()
