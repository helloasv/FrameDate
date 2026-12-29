#!/usr/bin/env python3
"""Local, manual-signing iOS archive/export. Never uploads or refreshes profiles."""
import argparse
import datetime as dt
import hashlib
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
APP = "io.github.helloasv.FrameDate"
WIDGET = APP + ".Widget"
GROUP = "group." + APP
VERSION, BUILD = "1.0.0", "2"
RESOURCES = {
    "sunrise.jpg": "prototype/media/sunrise.jpg",
    "poetry.webp": "prototype/media/poetry.webp",
    "season.webp": "shared/season.webp",
    "catalog.json": "shared/catalog.json",
    **{name: "shared/fonts/" + name for name in
       ("DayInk.ttf", "DayNote.ttf", "DayLatin.ttf", "Notices.txt")},
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def run(*args, capture=False):
    result = subprocess.run([str(x) for x in args], check=True,
                            stdout=subprocess.PIPE if capture else None,
                            stderr=subprocess.PIPE if capture else None)
    return result.stdout if capture else None


def load_plist(path):
    with Path(path).open("rb") as stream:
        return plistlib.load(stream)


def profile(path):
    return plistlib.loads(run("security", "cms", "-D", "-i", path, capture=True))


def check_profile(value, bundle_id, team, now=None):
    now = now or dt.datetime.now(dt.timezone.utc)
    expires = value.get("ExpirationDate")
    require(isinstance(expires, dt.datetime), "Profile has no expiration date")
    if expires.tzinfo is None:
        expires = expires.replace(tzinfo=dt.timezone.utc)
    require(expires > now, "Provisioning profile expired")
    require(value.get("TeamIdentifier") == [team], "Profile TeamIdentifier mismatch")
    require("iOS" in value.get("Platform", []), "Profile is not for iOS")
    require(not value.get("ProvisionedDevices") and not value.get("ProvisionsAllDevices"),
            "App Store distribution profile required (no devices / enterprise)")
    ent = value.get("Entitlements", {})
    require(ent.get("get-task-allow") is False, "Distribution profile must disable debugging")
    require(ent.get("beta-reports-active") is True, "App Store profile required")
    prefixes = value.get("ApplicationIdentifierPrefix", [])
    require(len(prefixes) == 1, "Profile must have one App ID prefix")
    app_id = prefixes[0] + "." + bundle_id
    require(ent.get("application-identifier") == app_id, "Profile App ID mismatch")
    require(ent.get("com.apple.developer.team-identifier") == team, "Profile team entitlement mismatch")
    require(GROUP in ent.get("com.apple.security.application-groups", []), "Profile lacks App Group")
    require(value.get("DeveloperCertificates"), "Profile lacks distribution certificates")
    require(re.fullmatch(r"[A-Za-z0-9-]+", value.get("UUID", "")), "Invalid profile UUID")
    return app_id


def check_entitlements(ent, app_id, team):
    require(ent.get("application-identifier") == app_id, "Signed application-identifier mismatch")
    require(ent.get("com.apple.developer.team-identifier") == team, "Signed team entitlement mismatch")
    require(ent.get("com.apple.security.application-groups") == [GROUP], "Signed App Group mismatch")
    require(ent.get("get-task-allow", False) is False, "Signed executable permits debugging")


def check_info(info, bundle_id):
    require(info.get("CFBundleIdentifier") == bundle_id, "Bundle ID mismatch")
    require(info.get("CFBundleShortVersionString") == VERSION, "Expected version " + VERSION)
    require(str(info.get("CFBundleVersion")) == BUILD, "Expected build " + BUILD)
    require(info.get("CFBundleSupportedPlatforms") == ["iPhoneOS"], "Device iPhoneOS build required")
    executable = info.get("CFBundleExecutable", "")
    require(executable and Path(executable).name == executable, "Invalid executable name")
    return executable


def check_resources(bundle):
    for name, source in RESOURCES.items():
        target = bundle / name
        require(target.is_file(), "Missing resource: " + name)
        require(hashlib.sha256(target.read_bytes()).digest() ==
                hashlib.sha256((ROOT / source).read_bytes()).digest(), "Resource differs from checkout: " + name)
    require((bundle / "PrivacyInfo.xcprivacy").is_file(), "Missing PrivacyInfo.xcprivacy")
    load_plist(bundle / "PrivacyInfo.xcprivacy")


def verify_bundle(bundle, bundle_id, team):
    executable = bundle / check_info(load_plist(bundle / "Info.plist"), bundle_id)
    require(executable.is_file(), "Missing executable")
    run(sys.executable, ROOT / ".github/scripts/check-ios-release.py", executable)
    check_resources(bundle)
    value = profile(bundle / "embedded.mobileprovision")
    app_id = check_profile(value, bundle_id, team)
    run("codesign", "--verify", "--deep", "--strict", "--verbose=2", bundle)
    ent = plistlib.loads(run("codesign", "-d", "--entitlements", ":-", bundle, capture=True))
    check_entitlements(ent, app_id, team)
    # codesign sends its display output to stderr, even on success.
    displayed = subprocess.run(["codesign", "-dvv", str(bundle)], check=True,
                               capture_output=True).stderr.decode("utf-8", errors="replace")
    require("TeamIdentifier=" + team in displayed.splitlines(), "Code signature TeamIdentifier mismatch")
    require(any(line.startswith(("Authority=Apple Distribution:", "Authority=iPhone Distribution:"))
                for line in displayed.splitlines()), "Apple Distribution signing identity required")
    with tempfile.TemporaryDirectory(prefix="framedate-cert-") as directory:
        prefix = Path(directory) / "signer"
        run("codesign", "-d", "--extract-certificates", prefix, bundle)
        certificate = Path(str(prefix) + "0")
        require(certificate.read_bytes() in value["DeveloperCertificates"],
                "Signing certificate is not authorized by embedded profile")
        run("security", "verify-cert", "-c", certificate, "-p", "codeSign")
        run("openssl", "x509", "-inform", "DER", "-in", certificate, "-checkend", "0", "-noout")


def verify_app(app, team):
    require(app.is_dir() and app.suffix == ".app", "Expected .app bundle")
    widgets = sorted((app / "PlugIns").glob("*.appex"))
    require(len(widgets) == 1, "Expected exactly one embedded widget")
    require(not list(app.rglob("*.xctest")), "Test bundle in release product")
    verify_bundle(app, APP, team)
    verify_bundle(widgets[0], WIDGET, team)
    print("Verified signed distribution app + widget: 1.0.0 (2), resources and capture markers")


def extract_ipa(path, destination):
    with zipfile.ZipFile(path) as archive:
        for entry in archive.infolist():
            name = entry.filename
            require("\\" not in name and not name.startswith("/") and
                    ".." not in Path(name).parts, "Unsafe IPA member")
            require((entry.external_attr >> 16) & 0o170000 != 0o120000, "Symlinks are not accepted in IPA")
        archive.extractall(destination)
    apps = list((destination / "Payload").glob("*.app"))
    require(len(apps) == 1, "Expected exactly one IPA app")
    # zipfile does not restore executable permission bits; codesign needs them.
    with zipfile.ZipFile(path) as archive:
        for entry in archive.infolist():
            target = destination / entry.filename
            if target.is_file():
                target.chmod((entry.external_attr >> 16) & 0o777 or 0o644)
    return apps[0]


def verify(path, team):
    if path.suffix == ".ipa":
        with tempfile.TemporaryDirectory(prefix="framedate-ipa-") as directory:
            verify_app(extract_ipa(path, Path(directory)), team)
    elif path.suffix == ".xcarchive":
        apps = list((path / "Products/Applications").glob("*.app"))
        require(len(apps) == 1, "Expected one archived application")
        archive_info = load_plist(path / "Info.plist").get("ApplicationProperties", {})
        require(archive_info.get("CFBundleIdentifier") == APP, "Archive bundle ID mismatch")
        require(archive_info.get("Team") == team, "Archive team mismatch")
        verify_app(apps[0], team)
    else:
        verify_app(path, team)


def isolated_spec(text, team, app_uuid, widget_uuid):
    require(re.findall(r"(?m)^    CURRENT_PROJECT_VERSION:\s*(\S+)\s*$", text) == [BUILD],
            "Normal project must declare CURRENT_PROJECT_VERSION: " + BUILD)
    require(re.findall(r"(?m)^    MARKETING_VERSION:\s*(\S+)\s*$", text) == [VERSION],
            "Normal project must declare MARKETING_VERSION: " + VERSION)
    for bundle_id, uuid in ((APP, app_uuid), (WIDGET, widget_uuid)):
        line = "        PRODUCT_BUNDLE_IDENTIFIER: " + bundle_id
        require(text.splitlines().count(line) == 1, "Unexpected target settings in project.yml")
        text = text.replace(line + "\n", line + "\n" +
                            "        DEVELOPMENT_TEAM: '" + team + "'\n" +
                            "        CODE_SIGN_STYLE: Manual\n" +
                            "        CODE_SIGN_IDENTITY: Apple Distribution\n" +
                            "        PROVISIONING_PROFILE_SPECIFIER: '" + uuid + "'\n")
    return text


def stage_snapshot(snapshot, team, app_uuid, widget_uuid):
    """Stage the normal project and its external inputs without editing the checkout."""
    shutil.copytree(ROOT / "ios", snapshot / "ios", ignore=shutil.ignore_patterns(
        "*.xcodeproj", "*.xcworkspace", "build", "DerivedData", "xcuserdata"))
    shutil.copytree(ROOT / "shared", snapshot / "shared")
    for relative in ("prototype/media/sunrise.jpg", "prototype/media/poetry.webp",
                     "tests/date-cases.json"):
        target = snapshot / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / relative, target)
    spec = snapshot / "ios/project.yml"
    spec.write_text(isolated_spec(spec.read_text(encoding="utf-8"), team, app_uuid, widget_uuid),
                    encoding="utf-8")
    return spec


def archive_release(args):
    output = args.output.resolve()
    require(not output.exists(), "Output path already exists; choose a new private directory")
    require(not output.is_relative_to(ROOT), "Release output must be outside the repository")
    app_profile, widget_profile = profile(args.app_profile), profile(args.widget_profile)
    for value, bundle_id in ((app_profile, APP), (widget_profile, WIDGET)):
        check_profile(value, bundle_id, args.team)
    # Some Xcode versions print help on stderr. Inspect the installed tool, not a stale option list.
    help_result = subprocess.run(["xcodebuild", "-help"], check=True, capture_output=True)
    help_text = (help_result.stdout + help_result.stderr).decode("utf-8", errors="replace")
    require("app-store-connect" in help_text, "Installed Xcode lacks app-store-connect export; upgrade Xcode")
    output.mkdir(parents=True, mode=0o700)
    environment = []
    for command in (("xcodebuild", "-version"),
                    ("xcrun", "--sdk", "iphoneos", "--show-sdk-version"),
                    ("xcodegen", "--version"),
                    ("git", "-C", ROOT, "rev-parse", "HEAD"),
                    ("git", "-C", ROOT, "status", "--short")):
        environment.append("$ " + " ".join(str(part) for part in command) + "\n" +
                           run(*command, capture=True).decode("utf-8", errors="replace"))
    (output / "Environment.txt").write_text("\n".join(environment), encoding="utf-8")
    installed = []
    try:
        profiles = Path.home() / "Library/MobileDevice/Provisioning Profiles"
        profiles.mkdir(parents=True, exist_ok=True)
        for source, value in ((args.app_profile, app_profile), (args.widget_profile, widget_profile)):
            target = profiles / (value["UUID"] + ".mobileprovision")
            if target.exists():
                require(target.read_bytes() == source.read_bytes(), "Installed profile UUID conflicts")
            else:
                with target.open("xb") as stream:
                    stream.write(source.read_bytes())
                installed.append(target)
                target.chmod(0o600)
        with tempfile.TemporaryDirectory(prefix="framedate-release-") as directory:
            snapshot = Path(directory)
            spec = stage_snapshot(snapshot, args.team, app_profile["UUID"], widget_profile["UUID"])
            run("xcodegen", "generate", "--spec", spec, "--project", snapshot / "ios")
            archived = output / "FrameDate.xcarchive"
            run("xcodebuild", "-project", snapshot / "ios/FrameDate.xcodeproj", "-scheme", "FrameDate",
                "-configuration", "Release", "-destination", "generic/platform=iOS",
                "-archivePath", archived, "-derivedDataPath", snapshot / "DerivedData", "archive")
            verify(archived, args.team)  # Fail before export on any signature/content mismatch.
            options = output / "ExportOptions.plist"
            with options.open("wb") as stream:
                plistlib.dump({"method": "app-store-connect", "destination": "export",
                               "teamID": args.team, "signingStyle": "manual",
                               "signingCertificate": "Apple Distribution",
                               "provisioningProfiles": {APP: app_profile["UUID"], WIDGET: widget_profile["UUID"]},
                               "manageAppVersionAndBuildNumber": False, "uploadSymbols": False}, stream)
            run("xcodebuild", "-exportArchive", "-archivePath", archived,
                "-exportPath", output / "export", "-exportOptionsPlist", options)
            ipas = list((output / "export").glob("*.ipa"))
            require(len(ipas) == 1, "Export did not produce exactly one IPA")
            verify(ipas[0], args.team)
            digest = hashlib.sha256(ipas[0].read_bytes()).hexdigest()
            (output / "SHA256.txt").write_text(digest + "  export/" + ipas[0].name + "\n", encoding="utf-8")
            (output / "VERIFIED.txt").write_text(
                "Local signed archive and exported IPA verified: 1.0.0 (2).\n"
                "No upload performed. Device installation and App Store validation pending.\n",
                encoding="utf-8")
            print("Local export verified:", ipas[0])
    finally:
        for path in installed:
            path.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    archive = commands.add_parser("archive", help="Archive, verify, export locally, verify IPA")
    archive.add_argument("--team", required=True, help="10-character Apple Team ID; not stored in checkout")
    archive.add_argument("--app-profile", required=True, type=Path)
    archive.add_argument("--widget-profile", required=True, type=Path)
    archive.add_argument("--output", required=True, type=Path, help="New directory outside checkout")
    check = commands.add_parser("verify", help="Verify a signed .xcarchive, .ipa or .app against this checkout")
    check.add_argument("path", type=Path)
    check.add_argument("--team", required=True)
    args = parser.parse_args()
    try:
        require(sys.platform == "darwin", "macOS with full Xcode is required; no unsigned fallback")
        require(re.fullmatch(r"[A-Z0-9]{10}", args.team), "Expected 10-character Apple Team ID")
        if args.command == "archive":
            archive_release(args)
        else:
            verify(args.path.resolve(), args.team)
    except (ValueError, OSError, subprocess.CalledProcessError, plistlib.InvalidFileException,
            zipfile.BadZipFile) as error:
        print("STOP:", error, file=sys.stderr)
        if isinstance(error, subprocess.CalledProcessError) and error.stderr:
            print(error.stderr.decode("utf-8", errors="replace"), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
