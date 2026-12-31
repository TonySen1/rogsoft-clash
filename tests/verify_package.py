#!/usr/bin/env python3
"""
Verification suite for RogClash packages (lite & full).
Requires PyYAML, cryptography and sh with awk, hexdump, openssl, curl and python3. Set ROGCLASH_TEST_SHELL to run via e.g.
"wsl -d docker-desktop -- busybox sh" on Windows.
Checks koolshare/rogsoft ks_tar_install.sh compliance, ELF64 aarch64 header,
BusyBox ash pitfalls, ASP/JS syntax, and Smart Override YAML generation.
"""

import base64
import hashlib
import hmac
import json
import os
import re
import shlex
import shutil
import struct
import subprocess
import tarfile
from pathlib import Path

import yaml
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes  # type: ignore[import-not-found]

ROOT = Path(__file__).resolve().parent.parent
DIST_DIR = ROOT / "dist"


def assert_true(cond: bool, msg: str) -> None:
    if not cond:
        raise AssertionError(msg)


def verify_tarball(tar_path: Path, is_full: bool) -> None:
    print(f"=== Verifying {tar_path.name} ===")
    assert_true(tar_path.exists(), f"Missing tarball: {tar_path}")

    with tarfile.open(tar_path, "r:gz") as tf:
        def read_member(member: tarfile.TarInfo) -> bytes:
            stream = tf.extractfile(member)
            if stream is None:
                raise AssertionError(f"Not a regular file: {member.name}")
            with stream:
                return stream.read()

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
            "rogclash/scripts/rogclash_neo.sh",
            "rogclash/scripts/rogclash_update.sh",
            "rogclash/scripts/rogclash_status.sh",
            "rogclash/scripts/rogclash_check_update.sh",
        ]
        for req in required:
            assert_true(req in members, f"Missing required entry: {req}")

        # 3. .valid must contain hnd
        valid_txt = read_member(members["rogclash/.valid"]).decode("utf-8").strip()
        assert_true("hnd" in valid_txt.split(), f".valid must contain 'hnd', got: {valid_txt!r}")

        # 4. install.sh must NOT contain detect_package or ks_tar_install (ks_tar_install.sh step 12)
        inst_bytes = read_member(members["rogclash/install.sh"])
        inst_txt = inst_bytes.decode("utf-8")
        assert_true("detect_package" not in inst_txt, "install.sh contains forbidden 'detect_package'")
        assert_true("ks_tar_install" not in inst_txt, "install.sh contains forbidden 'ks_tar_install'")
        assert_true((members["rogclash/install.sh"].mode & 0o111) != 0, "install.sh must be executable")

        # 5. All .sh files: LF only, executable, no bashisms
        for name, m in members.items():
            if name.endswith(".sh"):
                assert_true((m.mode & 0o111) != 0, f"Script not executable: {name}")
                raw = read_member(m)
                assert_true(b"\r\n" not in raw, f"CRLF found in {name}")
                txt = raw.decode("utf-8")
                assert_true(not txt.startswith("#!/bin/bash"), f"Use #!/bin/sh instead of bash in {name}")
                assert_true(not re.search(r"(?<!\S)\[\[(?=\s)", txt), f"Bashism '[[' found in {name}")

        # 6. ASP check: LF only, balanced <script>, JS syntax check if node available
        asp_raw = read_member(members["rogclash/webs/Module_rogclash.asp"])
        assert_true(b"\r\n" not in asp_raw, "CRLF found in Module_rogclash.asp")
        asp_txt = asp_raw.decode("utf-8")
        assert_true("/* W3C rogcss */" in asp_txt, "Missing /* W3C rogcss */ marker in ASP")
        assert_true("/* W3C asuscss */" in asp_txt, "Missing /* W3C asuscss */ marker in ASP")
        assert_true(asp_txt.count("<script") == asp_txt.count("</script>"), "Unbalanced <script> tags in ASP")

        node = shutil.which("node")
        if node:
            import tempfile
            scripts = re.findall(r"<script[^>]*>(.*?)</script>", asp_txt, flags=re.DOTALL)
            inline_js = "\n".join(s for s in scripts if s.strip())
            with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False, encoding="utf-8") as tf_js:
                tf_js.write(inline_js)
                js_path = tf_js.name
            try:
                proc = subprocess.run([node, "--check", js_path], capture_output=True, text=True, check=False)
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


CORE = (ROOT / "rogclash/scripts/rogclash_core.sh").read_text(encoding="utf-8")


def run_core(script: str) -> str:
    # Run production functions without sourcing the router environment or dispatcher.
    functions = CORE[CORE.index("get_data_dir()"):CORE.index('case "$1" in')]
    functions = functions.replace("/tmp/rogclash", "$work")
    setup = """
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
rogclash_data_dir="$work"
echo_date() { :; }
mkdir -p "$work/config"
"""
    shell = shlex.split(os.environ.get("ROGCLASH_TEST_SHELL", "sh"))
    proc = subprocess.run(
        [*shell, "-s"], input=(functions + setup + script).encode(),
        capture_output=True, timeout=30, check=False,
    )
    assert_true(proc.returncode == 0, proc.stderr.decode(errors="replace")[-500:])
    return proc.stdout.decode()


def test_core_memory() -> None:
    output = run_core(r"""
set -e
export work
cat > "$work/mihomo" <<'SH'
#!/bin/sh
printf '%s %s %s\n' "$1" "$GOGC" "$GOMEMLIMIT" >> "$work/calls"
SH
chmod 755 "$work/mihomo"
get_mihomo_bin() { echo "$work/mihomo"; }
ensure_ui() { :; }
prepare_runtime_data() { :; }
persist_geosite() { :; }
generate_config() { echo 'proxies: []' > "$work/config.yaml"; }
pidof() { :; }
setup_crons() { :; }
sh() { :; }
netstat() { echo '127.0.0.1:9090 LISTEN'; }
# Wait for the short-lived recorder, then simulate a live controller.
sleep() { wait "$(cat "$work/mihomo.pid")"; }
kill() { [ "$1" = -0 ]; }
unset GOGC GOMEMLIMIT
start_core
[ -z "${GOGC+x}${GOMEMLIMIT+x}" ]
export GOGC=45 GOMEMLIMIT=192MiB
start_core
cat "$work/calls"
""")
    assert output.splitlines() == [
        "-t 20 128MiB", "-d 20 128MiB",
        "-t 45 192MiB", "-d 45 192MiB",
    ]
    print("  [PASS] Core validation and startup Go memory defaults and overrides")


def test_smart_override() -> None:
    ns = "nameserver-policy"
    proxy = "proxy-server-nameserver-policy"
    private = {"+.node.test": ["https://private.test/dns-query#DIRECT", "1.1.1.1"]}
    separate = {"+.proxy.test": "https://other.test/query"}
    block = """nameserver-policy: # private
  # comment
  '+.node.test':
    - https://private.test/dns-query#DIRECT
    - 1.1.1.1 # secondary"""
    explicit = "proxy-server-nameserver-policy: { '+.proxy.test': https://other.test/query }"
    cases = [
        ("single", block, private, private),
        ("dual", explicit + "\n" + block, private, separate),
        ("proxy only", explicit, None, separate),
        ("empty", "nameserver-policy: {} # empty\nproxy-server-nameserver-policy: null", None, None),
        ("mirror", block + "\nproxy-server-nameserver-policy: { }", private, private),
        ("nested empty", "nameserver-policy:\n  {} # empty\nproxy-server-nameserver-policy:\n  Null", None, None),
        ("comments", "nameserver-policy:\n  # ignored\nproxy-server-nameserver-policy: ~", None, None),
    ]
    for width, newline in [(2, "\n"), (4, "\r\n")]:
        for name, policies, expected_ns, expected_proxy in cases:
            label = f"{name}, indent={width}"
            children = "enable: false\n" + policies + "\nnameserver:\n  - 114.114.114.114"
            lines = ["port: 7890", "dns: # subscription", "# comment"]
            for line in children.splitlines():
                depth = 1 + (len(line) - len(line.lstrip())) // 2
                lines.append(" " * (depth * width) + line.lstrip())
            lines.extend([
                "proxies:", "  - {name: HK-01, type: ss, server: 1.2.3.4, port: 443}",
                "rules:", "  - MATCH,PROXY", "extra:", "  dns:", "    nameserver-policy: {x: y}",
            ])
            source = newline.join(lines) + newline
            out = run_core(f"""cat > "$work/config/local.yaml" <<'SOURCE'
{source}SOURCE
generate_config || exit 1
cat "$work/config.yaml"
""")
            config = yaml.safe_load(out)
            dns = config["dns"]
            assert_true(out.count("\ndns:") == 1 and "\r" not in out, label)
            assert_true(dns["enable"] is True and dns["use-hosts"] is True, label)
            for key, expected in [(ns, expected_ns), (proxy, expected_proxy)]:
                assert_true((key not in dns) if expected is None else dns.get(key) == expected, f"{label}: {key}")
            assert_true("port" not in config and "114.114.114.114" not in out, label)
            assert_true(config["proxies"][0]["name"] == "HK-01" and config["rules"] == ["MATCH,PROXY"], label)
    print("  [PASS] Smart Override YAML and DNS policies")


def test_post_action() -> None:
    node = shutil.which("node")
    if not node:
        print("  [SKIP] Node unavailable for post_action")
        return
    page = (ROOT / "rogclash/webs/Module_rogclash.asp").read_text(encoding="utf-8")
    post = page[page.index("function post_action("):page.index("function sub_op(")]
    log = page[page.index("function get_log("):].split("</script>", 1)[0]
    harness = """
const assert = require("node:assert/strict");
const area = {value: "旧日志"};
let tab, request, actionSequence = 0, logTimer = null, pendingReloadAfterUpdate = true;
const E = id => { assert.equal(id, "log_content_text"); return area; };
const switch_tab = id => { tab = id; };
const collect_dbus = () => ({});
const $ = {ajax: options => { request = options; }};
get_log();
const stale = request;
post_action(1, null, true);
assert.equal(area.value, "正在提交指令，请稍候...");
stale.success("旧日志");
assert.equal(area.value, "正在提交指令，请稍候...");
const first = request;
first.success("<html>login</html>");
assert.match(area.value, /返回异常.*登录会话可能已超时.*刷新页面重新登录后再试/);
assert.equal(pendingReloadAfterUpdate, false);
tab = "other";
post_action(2, null, false);
first.error();
assert.equal(area.value, "正在提交指令，请稍候...");
request.error({}, "parsererror");
assert.match(area.value, /提交失败.*登录会话可能已超时.*刷新页面重新登录后再试/);
assert.equal(tab, "tab_log");
post_action(3, null, true);
request.success({result: String(JSON.parse(request.data).id)});
assert.equal(request.url, "/_temp/rogclash_log.txt");
"""
    subprocess.run([node, "-"], input=(post + log + harness).encode(), check=True, timeout=10)
    print("  [PASS] Action feedback, session errors and stale log suppression")


def test_diag() -> None:
    status = (ROOT / "rogclash/scripts/rogclash_status.sh").read_text(encoding="utf-8")
    status = status[status.index("PID=$(pidof"):status.index("UI_OK=0")]
    mocks = r"""
nvram() { :; }
df() { :; }
modprobe() { return 1; }
iptables() { :; }
nslookup() { :; }
pidof() { [ "$mode" != stopped ] && echo 123; }
get_mihomo_bin() { echo mock_core; }
mock_core() { echo "$1" >> "$work/launch"; echo fallback; }
rogclash_ctrl_port=9091
rogclash_ctrl_secret=test
curl() {
    case "$*" in
        *"Authorization: Bearer test"*"127.0.0.1:9091/version")
            echo probe >> "$work/api"
            case "$mode" in
                running) printf '{"meta":true,"version": "v1.2.3"}\n200' ;;
                malformed) printf '{}\n200' ;;
                denied) printf '{"version":"unexpected"}\n401' ;;
                *) return 1 ;;
            esac ;;
    esac
}
"""
    for mode in ("running", "stopped", "timeout", "malformed", "denied"):
        out = run_core(mocks + f"""
mode={mode}
diag
echo "calls=$(cat "$work/launch" 2>/dev/null)"
echo "api=$(cat "$work/api" 2>/dev/null)"
""")
        version, calls = ("v1.2.3", "") if mode == "running" else ("fallback", "-v")
        probe = "" if mode == "stopped" else "probe"
        assert_true(f"Mihomo 内核: {version}" in out and f"calls={calls}\napi={probe}\n" in out, mode)
        status_out = run_core(mocks + f"""
mode={mode}
DATA_DIR="$work"
MIHOMO_BIN=mock_core
mock_core() {{ echo "$1" >> "$work/launch"; echo 'Mihomo Meta fallback'; }}
{status}
echo "version=$MIHOMO_VER"
echo "calls=$(cat "$work/launch" 2>/dev/null)"
echo "api=$(cat "$work/api" 2>/dev/null)"
""")
        assert status_out == f"version={version}\ncalls={calls}\napi={probe}\n", mode
    print("  [PASS] Diagnostic and status API preference and binary fallback")


# Independent reference for the 0.48.2.6 wire format.
API_KEYS = (
    bytes.fromhex("4f33fced0a4fda183ff7dafa213298d86c6095621ace17fba6f5ed04759337cf"),
    bytes.fromhex("5f995f552937ff859a4f9410bab095d1d3d4f2d1a4598fc5c976eae10e229f57"),
)
FIELD_KEYS = bytes(range(1, 33)), bytes(range(33, 65))
YAML_BODY = b"proxies: []\r\n# test\r\n"


def ctr(data: bytes, key: bytes, nonce: bytes) -> bytes:
    cipher = Cipher(algorithms.AES(key), modes.CTR(nonce + bytes(8))).encryptor()
    return cipher.update(data) + cipher.finalize()


def seal(data: bytes) -> str:
    nonce = bytes.fromhex("0001abff12345678")
    payload = nonce + ctr(data, FIELD_KEYS[0], nonce)
    tag = hmac.digest(FIELD_KEYS[1], payload, "sha256")[:8]
    return base64.urlsafe_b64encode(payload + tag).decode()


def open_request(body: str) -> bytes:
    request = json.loads(body)
    assert request == {"data": request["data"], "md5": ""}
    raw = base64.urlsafe_b64decode(request["data"])
    assert hmac.digest(API_KEYS[1], raw[:-8], "sha256")[:8] == raw[-8:]
    return ctr(raw[8:-8], API_KEYS[0], raw[:8])


def run_neo(script: str) -> str:
    scripts = ROOT / "rogclash/scripts"
    neo = (scripts / "rogclash_neo.sh").read_text(encoding="utf-8")
    sub = (scripts / "rogclash_sub.sh").read_text(encoding="utf-8")
    download = sub[sub.index("download_yaml()"):sub.index("add_sub()")]
    # Some ash versions discard function locals before the subshell EXIT trap.
    assert not re.search(r"^\s*local\b[^\n]*\bstage\b", download, re.MULTILINE)
    setup = r"""
set -e
umask 077
work=$(mktemp -d)
trap 'if [ -n "$server" ]; then kill "$server" 2>/dev/null || :; fi; rm -rf "$work"' EXIT
DATA_DIR=$work
mkdir "$work/config"
echo_date() { :; }
pidof() { echo 1; }
hostname() { printf 'box"\\test\t1\n'; }
id() { echo 42; }
cat > "$work/neo.sh" <<'NEO'
"""
    neo = neo.replace("/proc/self/status", '"$DATA_DIR/status"')
    neo = neo.replace("/tmp/rogclash-neo", '"$DATA_DIR/rogclash-neo"')
    source = setup + neo.replace("/etc/machine-id", '"$DATA_DIR/machine"') + 'NEO\n. "$work/neo.sh"\n'
    source += download.replace("/koolshare/scripts/rogclash_neo.sh", '"$work/neo.sh"')
    shell = shlex.split(os.environ.get("ROGCLASH_TEST_SHELL", "sh"))
    proc = subprocess.run(
        [*shell, "-s"], input=(source + script).encode(), capture_output=True, timeout=45, check=False,
    )
    assert_true(proc.returncode == 0, proc.stderr.decode(errors="replace")[-500:])
    return proc.stdout.decode()


def test_neo_crypto() -> None:
    token = seal(YAML_BODY)
    raw = base64.urlsafe_b64decode(token)
    bad = base64.urlsafe_b64encode(raw[:-1] + bytes([raw[-1] ^ 1])).decode()
    result = run_neo(rf"""
printf 'proxies: []\r\n# test\r\n' > "$work/plain"
neo_encrypt "$NEO_FIELD_ENC" "$NEO_FIELD_MAC" 0001abff12345678 < "$work/plain"
echo
printf ' \n {token} \r\n' > "$work/input"
neo_decode_subscription "$work/input"
neo_decode_subscription "$work/plain"
for invalid in '{bad}' 'AAAA' 'abc' 'A=B=' 'ABC===' 'a+b/' 'AA BB'; do
    printf '%s' "$invalid" > "$work/input"
    if neo_decrypt "$work/input" "$NEO_FIELD_ENC" "$NEO_FIELD_MAC"; then exit 1; fi
done
printf '%s' '{bad}' > "$work/input"
if neo_decode_subscription "$work/input"; then exit 1; fi
""")
    assert result == token + "\n" + YAML_BODY.decode() * 2
    large = YAML_BODY + b"#" + b"x" * 65536
    encoded = seal(large)
    size = run_neo(f"""
cat > "$work/input" <<'TOKEN'
{encoded}
TOKEN
neo_decode_subscription "$work/input" > "$work/out"
wc -c < "$work/out"
""")
    assert int(size) == len(large)
    print("  [PASS] Neo ciphertext, authentication and plaintext detection")


def test_neo_proof() -> None:
    urls = [
        ("HTTPS://EXAMPLE.Org:443?neo=1#foo", "https://example.org", "/?neo=1"),
        ("http://EXAMPLE.ORG:80", "http://example.org", "/"),
        ("https://Ex.org:9443/a%2Fb?t=1&neo=0#f", "https://ex.org:9443", "/a%2Fb?t=1&neo=0"),
    ]
    script = """
NEO_NOW=1700000000
NEO_NONCE=abcdefghijklmnopqrstuvwx
echo broken > "$work/config/neo_instance_id"
"""
    for url, _, _ in urls:
        script += f"neo_request '{url}'\necho\necho ' ABCDEF0123456789ABCDEF0123456789 ' > \"$work/machine\"\n"
    script += 'stat -c %a "$work/config/neo_instance_id"\n'
    lines = run_neo(script).splitlines()
    assert lines.pop() == "600"
    proofs = [json.loads(open_request(line)) for line in lines]
    instance = proofs[0]["identity"]["instance_id"]
    assert re.fullmatch("[a-f0-9]{32}", instance)
    name = 'box"\\test\t1'
    for i, (proof, (_, origin, uri)) in enumerate(zip(proofs, urls, strict=True)):
        machine = "abcdef0123456789" * 2 if i else instance
        identity = {
            "hostname": name, "username": "root", "app_version": "0.48.2.6", "platform": "linux",
            "machine_source": "machine-id" if i else "instance-fallback",
            "user_source": "uid", "user_id": "42", "instance_id": instance,
            "machine_hash": hashlib.sha256(b"clash-neo-machine-v2\0linux\0" + machine.encode() + b"\0").hexdigest(),
            "collection_errors": [] if i else ["machine_identity_unavailable_or_invalid"], "version": 3,
        }
        assert proof == {
            "version": 2, "identity": identity, "generated_at": 1700000000, "expires_at": 1700000180,
            "nonce": "abcdefghijklmnopqrstuvwx", "api_origin_hash": hashlib.sha256(origin.encode()).hexdigest(),
            "scope_hash": hashlib.sha256(uri.encode()).hexdigest(), "platform": "linux",
            "device_name": name, "app_version": "0.48.2.6",
        }
    print("  [PASS] Neo device identity, lifetime and URL scope")


# Start the loopback fixture inside the shell's network namespace (also works in WSL NAT).
NEO_SERVER = r"""
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import json

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
        print(json.dumps([self.command, self.path, self.headers["User-Agent"],
                          self.headers["Content-Type"], body]), flush=True)
        redirect = "redirect" in self.path
        self.send_response(302 if redirect else 200)
        if redirect:
            self.send_header("Location", "/leak")
        self.end_headers()
        self.wfile.write(b"ENCRYPTED" if self.command == "POST" else b"proxies: []\n")

    do_POST = do_GET

server = HTTPServer(("127.0.0.1", 0), Handler)
Path("port").write_text(str(server.server_port))
server.serve_forever()
"""


def test_neo_http() -> None:
    server = NEO_SERVER.replace("ENCRYPTED", seal(YAML_BODY))
    output = run_neo(rf"""
cd "$work"
cat > server.py <<'PY'
{server}
PY
python3 server.py > requests &
server=$!
for i in 1 2 3 4 5; do [ -s port ] && break; sleep 1; done
export NO_PROXY=127.0.0.1 no_proxy=127.0.0.1
base=http://127.0.0.1:$(cat port)
echo "$base"
# Restrict only the router code. The fixture server and test harness use host tools.
unset -f id hostname
mkdir bin
for tool in awk cat chmod curl date grep head hexdump mkdir mv openssl rm sed stat tail tr uname wc; do
    ln -s "$(command -v "$tool")" "bin/$tool"
done
export PATH="$work/bin"
for tool in mktemp id hostname; do
    if command -v "$tool" >/dev/null; then exit 1; fi
done
uname -n
umask 022
(
    openssl() {{ echo 0123456789ab; }}
    path=$(neo_temp_dir "$work/collision")
    [ "$(stat -c %a "$path")" = 700 ]
    echo keep > "$path/marker"
    if neo_temp_dir "$work/collision" 2>/dev/null; then exit 1; fi
    [ "$(cat "$path/marker")" = keep ]
)
printf 'Name:\tawk\nUid:\t1000\t1001\t1002\t1003\n' > status
check_cleanup() {{
    for path in sub.* config/neo_instance_id.* rogclash-neo.*; do
        if [ -e "$path" ]; then echo "Neo temporary path leaked" >&2; exit 1; fi
    done
}}
download_yaml "$base/sub?t=abc&neo=1#frag" "$work/sub"
check_cleanup
cat sub
[ "$(stat -c %a sub)" = 600 ]
[ "$(stat -c %a config/neo_instance_id)" = 600 ]
rm status
if download_yaml "$base/redirect?neo=0" "$work/sub"; then exit 1; fi
check_cleanup
download_yaml "$base/plain?token=abc" "$work/sub"
cat sub
rogclash_sub_use_proxy=1
rogclash_mixed_port=$(cat port)
download_yaml "http://example.invalid/sub?neo=0" "$work/sub"
check_cleanup
cat requests
""").splitlines()
    base, hostname = output[:2]
    assert hostname
    assert output[2:5] == ["proxies: []", "# test", "proxies: []"]
    calls = [json.loads(line) for line in output[5:]]
    assert len(calls) == 4
    assert calls[2] == ["GET", "/plain?token=abc", "clash-verge/v1.7.7", None, ""]
    for index, path in [(0, "/sub?t=abc&neo=1"), (1, "/redirect?neo=0"), (3, "http://example.invalid/sub?neo=0")]:
        method, target, ua, content_type, body = calls[index]
        assert (method, target, ua, content_type) == ("POST", path, "clash-neo/openwrt/v0.48.2.6", "application/json")
        proof = json.loads(open_request(body))
        assert proof["identity"]["user_id"] == ("1001" if index == 0 else "0")
        assert proof["identity"]["hostname"] == proof["device_name"] == hostname
        origin = base if index != 3 else "http://example.invalid"
        assert proof["api_origin_hash"] == hashlib.sha256(origin.encode()).hexdigest()
        assert proof["scope_hash"] == hashlib.sha256(path.removeprefix(origin).encode()).hexdigest()
        assert re.fullmatch("[A-Za-z0-9_-]{24}", proof["nonce"])
        assert proof["expires_at"] == proof["generated_at"] + 180
    print("  [PASS] Neo POST, proxy, redirect rejection and GET without mktemp/id/hostname")


def main() -> None:
    verify_tarball(DIST_DIR / "rogclash_lite.tar.gz", is_full=False)
    verify_tarball(DIST_DIR / "rogclash_full.tar.gz", is_full=True)
    test_core_memory()
    test_smart_override()
    test_diag()
    test_post_action()
    test_neo_crypto()
    test_neo_proof()
    test_neo_http()
    print("ALL VERIFICATION CHECKS PASSED.")


if __name__ == "__main__":
    main()
