"""Sign a staged app using one non-exportable identity per macOS user."""
import os
from pathlib import Path
import re
import secrets
import subprocess
import sys
import tempfile

NAME = "Space Restore Local Signing"
KEYCHAIN = Path.home() / "Library/Keychains/login.keychain-db"
SECURITY = "/usr/bin/security"
CODESIGN = "/usr/bin/codesign"
OPENSSL = "/usr/bin/openssl"


def fingerprints():
    result = subprocess.run([SECURITY, "find-certificate", "-a", "-Z", "-c", NAME, KEYCHAIN],
                            check=True, capture_output=True, text=True)
    return re.findall(r"SHA-1 hash: ([0-9A-Fa-f]{40})", result.stdout)


def generate():
    # Never put passwords on the command line. Only encrypted keys touch disk.
    password = secrets.token_hex(32)
    line = (password + "\n").encode()
    with tempfile.TemporaryDirectory() as folder:
        Path(folder, "cert.cnf").write_text(f"""[req]
distinguished_name=dn
prompt=no
x509_extensions=signing
[dn]
CN={NAME}
[signing]
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=critical,codeSigning
""")
        subprocess.run([OPENSSL, "req", "-x509", "-newkey", "rsa:2048", "-days", "3650",
                        "-config", "cert.cnf", "-out", "cert.pem", "-keyout", "key.pem",
                        "-passout", "stdin"], cwd=folder, input=line, check=True, capture_output=True)
        subprocess.run([OPENSSL, "pkcs12", "-export", "-in", "cert.pem", "-inkey", "key.pem",
                        "-name", NAME, "-out", "SpaceRestoreSigning.p12", "-passin", "stdin", "-passout", "stdin"],
                       cwd=folder, input=line * 2, check=True)
        # No trusted applications. Let Keychain ask the user before private key use.
        command = f'import SpaceRestoreSigning.p12 -k "{KEYCHAIN}" -x -P {password} -T ""\n'
        subprocess.run([SECURITY, "-i"], input=command.encode(), cwd=folder, check=True,
                       capture_output=True)


def build_hash(app):
    info = subprocess.check_output([CODESIGN, "-dv", "--verbose=4", app],
                                   stderr=subprocess.STDOUT)
    # This project builds one native slice. Never compare just one slice of a universal app.
    if b"Mach-O thin (" not in info or b"Signature=adhoc" not in info:
        return None
    match = re.search(rb"^CandidateCDHashFull sha256=([0-9a-f]{64})$", info, re.M)
    return match.group(1) if match else None


def unchanged(candidate, installed):
    # Compare like signatures without touching the original app or using a private key.
    expected = build_hash(candidate)
    if not expected:
        return False
    with tempfile.TemporaryDirectory(dir=candidate.parent) as folder:
        copy = Path(folder) / installed.name
        subprocess.run(["/usr/bin/ditto", "--norsrc", installed, copy], check=True)
        result = subprocess.run([CODESIGN, "--force", "--sign", "-", "--preserve-metadata=flags,entitlements",
                                 copy], stderr=subprocess.PIPE)
        if result.returncode:
            sys.exit("Cannot compare builds. Existing app unchanged. Check app permissions.")
        return build_hash(copy) == expected


def sign(candidate, installed):
    if not KEYCHAIN.is_file() or any(c in str(KEYCHAIN) for c in '"\\\r\n'):
        sys.exit("Cannot access the login keychain. Leave the existing app in place.")
    certs = fingerprints()
    if installed.exists():
        info = subprocess.check_output([CODESIGN, "-dv", installed], stderr=subprocess.STDOUT)
        if b"Signature=adhoc" not in info:
            if len(certs) != 1:
                sys.exit("Missing or ambiguous signing certificate. Restore the original keychain.")
            verify(installed, certs[0])
            if unchanged(candidate, installed):
                sys.exit(10)  # Tell setup.sh to discard the staged copy.
    if not certs:
        print("Creating Space Restore Local Signing in your login Keychain.", flush=True)
        generate()
        certs = fingerprints()
    if len(certs) != 1:
        sys.exit("Expected one Space Restore signing certificate in the login keychain.")
    print("If Keychain asks, allow codesign to use SpaceRestoreSigning for this operation.", flush=True)
    subprocess.run([CODESIGN, "--force", "--options", "runtime", "--keychain", KEYCHAIN,
                    "--sign", certs[0], candidate], check=True)
    verify(candidate, certs[0])


def verify(app, fingerprint):
    requirement = f'=identifier "local.spacerestore.community" and certificate leaf = H"{fingerprint}"'
    subprocess.run([CODESIGN, "--verify", "--strict", "-R", requirement, app], check=True)


if __name__ == "__main__":
    os.umask(0o077)
    try:
        sign(Path(sys.argv[1]), Path(sys.argv[2]))
    except subprocess.CalledProcessError:
        sys.exit("Signing failed. Check the login keychain and approve only the expected signing request.")
