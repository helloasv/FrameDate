"""Portable negative/positive tests; no Xcode, signing, or network is invoked."""
import copy
import datetime as dt
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import zipfile

SPEC = importlib.util.spec_from_file_location("ios_release", Path(__file__).parents[1] / "tools/ios-release.py")
release = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(release)
TEAM = "A123456789"


class ReleaseChecks(unittest.TestCase):
    def setUp(self):
        self.profile = {
            "ExpirationDate": dt.datetime(2099, 1, 1), "TeamIdentifier": [TEAM],
            "Platform": ["iOS"], "ApplicationIdentifierPrefix": ["LEGACYPREF"],
            "UUID": "test-profile", "DeveloperCertificates": [b"certificate"],
            "Entitlements": {"get-task-allow": False, "beta-reports-active": True,
                             "application-identifier": "LEGACYPREF." + release.APP,
                             "com.apple.developer.team-identifier": TEAM,
                             "com.apple.security.application-groups": [release.GROUP]},
        }
        self.info = {"CFBundleIdentifier": release.APP, "CFBundleShortVersionString": "1.0.0",
                     "CFBundleVersion": "2", "CFBundleSupportedPlatforms": ["iPhoneOS"],
                     "CFBundleExecutable": "FrameDate"}

    def test_valid_profile_with_legacy_prefix(self):
        self.assertEqual(release.check_profile(self.profile, release.APP, TEAM), "LEGACYPREF." + release.APP)

    def test_profile_rejects_wrong_team_expiry_and_development(self):
        for key, value in (("TeamIdentifier", ["OTHERTEAM1"]),
                           ("ExpirationDate", dt.datetime(2000, 1, 1)),
                           ("ProvisionedDevices", ["device"]), ("ProvisionsAllDevices", True),
                           ("DeveloperCertificates", []), ("Platform", ["OSX"]),
                           ("UUID", "../bad")):
            with self.subTest(key=key):
                candidate = copy.deepcopy(self.profile)
                candidate[key] = value
                with self.assertRaises(ValueError):
                    release.check_profile(candidate, release.APP, TEAM)

    def test_profile_rejects_entitlement_mismatch(self):
        for key, value in (("get-task-allow", True), ("beta-reports-active", False),
                           ("application-identifier", TEAM + ".*"),
                           ("com.apple.developer.team-identifier", "OTHERTEAM1"),
                           ("com.apple.security.application-groups", [])):
            with self.subTest(key=key):
                candidate = copy.deepcopy(self.profile)
                candidate["Entitlements"][key] = value
                with self.assertRaises(ValueError):
                    release.check_profile(candidate, release.APP, TEAM)

    def test_signed_entitlements(self):
        ent = self.profile["Entitlements"].copy()
        release.check_entitlements(ent, "LEGACYPREF." + release.APP, TEAM)
        ent["com.apple.security.application-groups"] += ["group.unexpected"]
        with self.assertRaises(ValueError):
            release.check_entitlements(ent, "LEGACYPREF." + release.APP, TEAM)

    def test_info_requires_exact_release(self):
        self.assertEqual(release.check_info(self.info, release.APP), "FrameDate")
        for key, value in (("CFBundleIdentifier", release.WIDGET),
                           ("CFBundleShortVersionString", "0.1.0"), ("CFBundleVersion", "1"),
                           ("CFBundleSupportedPlatforms", ["iPhoneSimulator"]),
                           ("CFBundleExecutable", "../FrameDate")):
            with self.subTest(key=key):
                candidate = {**self.info, key: value}
                with self.assertRaises(ValueError):
                    release.check_info(candidate, release.APP)

    def test_spec_only_adds_manual_signing(self):
        original = (release.ROOT / "ios/project.yml").read_text(encoding="utf-8")
        # Fixture does not depend on whether the parallel release version edit has landed.
        original = original.replace("CURRENT_PROJECT_VERSION: 1\n", "CURRENT_PROJECT_VERSION: 2\n")
        original = original.replace("MARKETING_VERSION: 0.1.0\n", "MARKETING_VERSION: 1.0.0\n")
        configured = release.isolated_spec(original, TEAM, "app-profile", "widget-profile")
        self.assertEqual(configured.count("CODE_SIGN_STYLE: Manual"), 2)
        for uuid in ("app-profile", "widget-profile"):
            self.assertIn("PROVISIONING_PROFILE_SPECIFIER: '" + uuid + "'", configured)
        cleaned = "\n".join(line for line in configured.split("\n") if not any(
            token in line for token in ("DEVELOPMENT_TEAM:", "CODE_SIGN_STYLE:",
                                      "CODE_SIGN_IDENTITY:", "PROVISIONING_PROFILE_SPECIFIER:")))
        self.assertEqual(cleaned, original)
        with self.assertRaises(ValueError):
            release.isolated_spec(original.replace("MARKETING_VERSION: 1.0.0", "MARKETING_VERSION: 0.1.0"),
                                  TEAM, "app-profile", "widget-profile")

    def test_unsafe_ipa_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name in ("../outside", "/absolute", "Payload/../../outside", "Payload\\bad"):
                with self.subTest(name=name):
                    with zipfile.ZipFile(root / "bad.ipa", "w") as archive:
                        archive.writestr(name, "bad")
                    with self.assertRaises(ValueError):
                        release.extract_ipa(root / "bad.ipa", root / "extract")

    def test_symlink_ipa_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            with zipfile.ZipFile(root / "bad.ipa", "w") as archive:
                member = zipfile.ZipInfo("Payload/FrameDate.app/link")
                member.external_attr = 0o120777 << 16
                archive.writestr(member, "/outside")
            with self.assertRaises(ValueError):
                release.extract_ipa(root / "bad.ipa", root / "extract")

    def test_resources_require_exact_checkout_bytes_and_privacy_manifest(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            bundle = root / "FrameDate.app"
            bundle.mkdir()
            (root / "catalog.json").write_bytes(b"source")
            (bundle / "catalog.json").write_bytes(b"source")
            with patch.object(release, "ROOT", root), patch.object(
                    release, "RESOURCES", {"catalog.json": "catalog.json"}):
                with self.assertRaisesRegex(ValueError, "Missing PrivacyInfo"):
                    release.check_resources(bundle)
                with (bundle / "PrivacyInfo.xcprivacy").open("wb") as stream:
                    release.plistlib.dump({"NSPrivacyTracking": False}, stream)
                release.check_resources(bundle)
                (bundle / "catalog.json").write_bytes(b"changed")
                with self.assertRaisesRegex(ValueError, "Resource differs"):
                    release.check_resources(bundle)


if __name__ == "__main__":
    unittest.main()
