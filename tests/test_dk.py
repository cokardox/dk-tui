"""Unit & security-hygiene tests for dk-tui."""

from __future__ import annotations

import importlib.machinery
import importlib.util
import os
import re
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent


def load_dk_module():
    loader = importlib.machinery.SourceFileLoader("dk_mod", str(REPO_ROOT / "dk"))
    spec = importlib.util.spec_from_loader("dk_mod", loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    import sys
    sys.modules["dk_mod"] = mod
    loader.exec_module(mod)
    return mod


class TestDkCore(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.dk = load_dk_module()

    def test_parse_and_format_bytes(self) -> None:
        self.assertEqual(self.dk.parse_size_bytes("128MiB"), 128 * 1024 * 1024)
        self.assertEqual(self.dk.parse_size_bytes("1.5 GiB"), int(1.5 * 1024**3))
        self.assertEqual(self.dk.parse_size_bytes("invalid"), 0)
        self.assertEqual(self.dk.format_bytes(512 * 1024**2), "512 MiB")
        self.assertEqual(self.dk.format_bytes(2 * 1024**3), "2.00 GiB")

    def test_parse_published_ports(self) -> None:
        raw = "0.0.0.0:8880->80/tcp, [::]:8880->80/tcp, 127.0.0.1:5435->5432/tcp, 3000/tcp"
        self.assertEqual(self.dk.parse_published_ports(raw), [":8880", ":5435"])

    def test_parse_compose_metadata(self) -> None:
        sample = """
name: demo-stack

services:
  web:
    image: nginx:alpine
    network_mode: host
    environment:
      - PORT=8978
  worker:
    image: python:3.12-slim
"""
        with tempfile.TemporaryDirectory() as td:
            cf = Path(td) / "docker-compose.yml"
            cf.write_text(sample, encoding="utf-8")
            name, count, ports, is_host = self.dk.parse_compose_metadata(cf)
            self.assertEqual(name, "demo-stack")
            self.assertEqual(count, 2)
            self.assertEqual(ports, [":8978(host)"])
            self.assertTrue(is_host)

    def test_is_tty_alive_returns_false_for_pipe(self) -> None:
        r_fd, w_fd = os.pipe()
        try:
            self.assertFalse(self.dk.is_tty_alive(r_fd))
        finally:
            os.close(r_fd)
            os.close(w_fd)
        self.assertFalse(self.dk.is_tty_alive(-1))

    def test_no_sensitive_data_in_repo(self) -> None:
        """Guarantee no private IPs, credentials, tokens or hardcoded home paths leak into Git."""
        forbidden_patterns = [
            r"\b100\.\d{1,3}\.\d{1,3}\.\d{1,3}\b",
            r"\b192\.168\.\d{1,3}\.\d{1,3}\b",
            r"\b10\.\d{1,3}\.\d{1,3}\.\d{1,3}\b",
            r"/home/[a-zA-Z0-9._-]+/",
            r"BEGIN (?:RSA |OPENSSH |EC )?PRIVATE KEY",
            r"(?:PASSWORD|SECRET|API_KEY|ACCESS_TOKEN)\s*=\s*\S+",
        ]
        files_to_scan = [
            REPO_ROOT / "dk",
            REPO_ROOT / "install.sh",
            REPO_ROOT / "config.example.json",
            REPO_ROOT / "README.md",
            REPO_ROOT / "LICENSE",
            REPO_ROOT / "tests" / "test_dk.py",
        ]
        for fpath in files_to_scan:
            text = fpath.read_text(encoding="utf-8")
            for pat in forbidden_patterns:
                self.assertIsNone(
                    re.search(pat, text, re.IGNORECASE),
                    f"Patrón sensible '{pat}' detectado en {fpath.name}",
                )


if __name__ == "__main__":
    unittest.main()
