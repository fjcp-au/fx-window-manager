#!/usr/bin/env -S uv run --script
"""Create a self-signed code-signing identity named fx-window-manager.

Makes an RSA 3072 key and a 10-year certificate (CN only, no email or
organisation), imports both into the login keychain with /usr/bin/codesign
allowed to use the key, and trusts the certificate for code signing for this
user. The key never stays on disk: it lives in a temporary directory that is
deleted at the end. Stops at the first failure.
"""

import secrets
import subprocess
import sys
import tempfile
from pathlib import Path

NAME = "fx-window-manager"
OPENSSL = "/usr/bin/openssl"
KEYCHAIN = str(Path.home() / "Library/Keychains/login.keychain-db")

CONFIG = f"""\
[req]
distinguished_name = dn
prompt = no
x509_extensions = ext

[dn]
CN = {NAME}

[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
subjectKeyIdentifier = hash
"""


def run(*args: str, capture: bool = False) -> str:
    """Run a command; exit on failure."""
    shown = ["***" if a.startswith("pass:") or (i and args[i - 1] == "-P") else a
             for i, a in enumerate(args)]
    print("+", " ".join(shown))
    result = subprocess.run(args, capture_output=capture, text=True)
    if result.returncode != 0:
        if capture:
            sys.stderr.write(result.stdout + result.stderr)
        sys.exit(f"failed ({result.returncode}): {args[0]} {args[1] if len(args) > 1 else ''}")
    return result.stdout if capture else ""


def identity_exists() -> bool:
    """True if any certificate or identity named NAME is in the keychains."""
    found = subprocess.run(
        ["security", "find-certificate", "-c", NAME], capture_output=True
    )
    if found.returncode == 0:
        return True
    listing = subprocess.run(
        ["security", "find-identity", "-p", "codesigning"],
        capture_output=True,
        text=True,
    ).stdout
    return f'"{NAME}"' in listing


def main() -> None:
    if identity_exists():
        sys.exit(f"refused: a certificate or identity named {NAME!r} already exists")

    with tempfile.TemporaryDirectory(prefix="fx-signing-") as tmp:
        work = Path(tmp)
        work.chmod(0o700)
        config = work / "req.cnf"
        key = work / "key.pem"
        cert = work / "cert.pem"
        p12 = work / "identity.p12"
        config.write_text(CONFIG)
        password = secrets.token_hex(16)  # throwaway, only for the import

        run(OPENSSL, "req", "-x509", "-newkey", "rsa:3072", "-nodes", "-sha256",
            "-days", "3650", "-config", str(config),
            "-keyout", str(key), "-out", str(cert))
        key.chmod(0o600)

        subject = run(OPENSSL, "x509", "-in", str(cert), "-noout", "-subject",
                      capture=True).strip()
        print(subject)
        if subject.replace(" ", "") not in (f"subject=/CN={NAME}", f"subject=CN={NAME}"):
            sys.exit(f"unexpected subject: {subject}")

        # LibreSSL writes 3DES/SHA-1 PKCS#12, which `security import` reads.
        run(OPENSSL, "pkcs12", "-export", "-inkey", str(key), "-in", str(cert),
            "-name", NAME, "-out", str(p12), "-passout", f"pass:{password}")
        key.unlink()

        run("security", "import", str(p12), "-k", KEYCHAIN, "-f", "pkcs12",
            "-P", password, "-T", "/usr/bin/codesign")
        p12.unlink()

        print("Trusting it for code signing: answer the password dialog.")
        run("security", "add-trusted-cert", "-r", "trustRoot", "-p", "codeSign",
            "-k", KEYCHAIN, str(cert))

    listing = run("security", "find-identity", "-v", "-p", "codesigning",
                  capture=True)
    lines = [line for line in listing.splitlines() if f'"{NAME}"' in line]
    if len(lines) != 1:
        sys.exit(f"check failed: expected one valid identity {NAME!r}, got:\n{listing}")
    print("OK:", lines[0].strip())
    print(f"Sign with: codesign --sign {NAME} ...")
    print()
    print("To carry it to the other Mac (`security export` cannot pick one identity,")
    print("it would export every identity, so use Keychain Access):")
    print(f"  Keychain Access > login > My Certificates > right-click {NAME} > Export,")
    print("  as .p12 with a password. Then on the other Mac:")
    print(f"  security import {NAME}.p12 -k ~/Library/Keychains/login.keychain-db"
          " -f pkcs12 -T /usr/bin/codesign")
    print(f"  security find-certificate -c {NAME} -p > /tmp/{NAME}.pem")
    print(f"  security add-trusted-cert -r trustRoot -p codeSign"
          f" -k ~/Library/Keychains/login.keychain-db /tmp/{NAME}.pem")


if __name__ == "__main__":
    main()
