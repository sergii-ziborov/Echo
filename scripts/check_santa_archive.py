"""Inspect an exported, signed iOS IPA without contacting any services."""
import plistlib, sys, zipfile, hashlib, subprocess, tempfile
from pathlib import Path


def check_distribution_entitlements(binary, bundle):
    # Check the signed executable. A profile can authorize Game Center even
    # when the target omitted the entitlement from the actual signature.
    with tempfile.TemporaryDirectory() as directory:
        exe = Path(directory) / "executable"
        exe.write_bytes(binary)
        signature = subprocess.run(
            ["codesign", "-d", "--entitlements", ":-", str(exe)],
            capture_output=True, check=True,
        )
        entitlements = plistlib.loads(signature.stdout)
    if entitlements.get("com.apple.developer.game-center") is not True:
        raise ValueError(f"{bundle} lacks the signed Game Center entitlement")
    if entitlements.get("get-task-allow") is not False:
        raise ValueError(f"{bundle} does not have a distribution signature")
    print(bundle, "Game Center signed, debugging disabled")


file=Path(sys.argv[1])
expected_build = sys.argv[2] if len(sys.argv)>2 else "41"
with zipfile.ZipFile(file) as archive:
    assert archive.testzip() is None
    names=set(archive.namelist())
    ios="Payload/Echo.app/"
    watch=ios+"Watch/EchoWatch.app/"
    app="com.sergiiziborov.Echo"
    for base,bundle in [(ios,app),(watch,app+".watchkitapp")]:
        info=plistlib.loads(archive.read(base+"Info.plist"))
        assert info["CFBundleIdentifier"]==bundle
        assert info["CFBundleDisplayName"]=="Santa’s Time Loop"
        assert info["CFBundleShortVersionString"]==("2.0.1" if int(expected_build) >= 41 else "2.0.0") and info["CFBundleVersion"]==expected_build
        if base==watch: assert info["WKCompanionAppBundleIdentifier"]==app
        assert info.get("ITSAppUsesNonExemptEncryption") is False
        assert all(base+f"city{x:02}a.png" in names for x in range(1,31))
        if int(expected_build) >= 32:
            if base == watch:
                assert len([n for n in names if n.startswith(watch+"town-") and n.endswith(".jpg")])==30
            else:
                assert all(base+f in names for f in ("timeLid.png", "mitten.png"))
        if int(expected_build) >= 33:
            if base == watch:
                assert watch+"TillyWrist.jpg" in names and watch+"Minute.mp4" not in names
            else:
                for f in ["Minute.mp4","minute-music.m4a","minute-effects.m4a","MinuteDial.png","TillyPortrait.png","EchoSleigh.png"]:
                    assert archive.getinfo(ios+f).file_size > 20000, f
        for lang,display in (("en","Santa’s Time Loop"),("ru","Петля Санты")):
            assert plistlib.loads(archive.read(base+lang+".lproj/InfoPlist.strings"))["CFBundleDisplayName"]==display
        binary=archive.read(base+info["CFBundleExecutable"])
        if int(expected_build) >= 34:
            check_distribution_entitlements(binary, bundle)
        if int(expected_build) >= 36:
            frames = [f"leadDeer{i}" for i in range(8)] + [f"harnessDeer{i}" for i in range(1, 8)]
            for sprite in ("sleighEmpty", "giftSack", "deer", "harnessDeer", *frames):
                assert archive.getinfo(base + sprite + ".png").file_size > 10000, sprite
        if int(expected_build) >= 38 or base + "flightDriver.png" in names:
            for sprite, rows, pixels in (("Driver", 10, 192), ("Chassis", 1, 192), ("Cargo", 1, 192),
                                         ("Deer", 12, 96), ("Leader", 12, 96)):
                filename = base + "flight" + sprite + ".png"
                cell = pixels // 2 if base == watch else pixels
                with archive.open(filename) as image:
                    header = image.read(64)
                offset = header.index(b"IHDR") + 4
                assert int.from_bytes(header[offset:offset+4], "big") == 19 * cell, filename
                assert int.from_bytes(header[offset+4:offset+8], "big") == rows * cell, filename
            assert b"-teamCamera" not in binary
        if int(expected_build) >= 40:
            for sdk in (b"GADMobileAds", b"ca-app-pub-", b"ATTrackingManager", b"UnityAds", b"ApplovinSDK"):
                assert sdk not in binary, sdk
            if base == ios:
                for board in (b"santa.journey.v1", b"santa.endless.v1"):
                    assert board in binary, board
                movie = Path(__file__).resolve().parents[1] / "Echo/Christmas/Story/Minute.mp4"
                assert archive.read(base + movie.name) == movie.read_bytes()
                print("Journey and Endless Night board IDs and new story film verified")
            print(bundle, "no advertising SDK or tracking prompt detected")
        if int(expected_build) >= 39:
            side = 96 if base == watch else 192
            for name in ("milk.png", "gingerbread.png"):
                with archive.open(base + name) as sprite:
                    header = sprite.read(64)
                at = header.index(b"IHDR") + 4
                assert header[at:at+8] == side.to_bytes(4, "big") * 2, base + name
            assert b"-treatsDemo" not in binary
            print(bundle, "milk and gingerbread sprites verified", side)
        if int(expected_build) >= 37:
            root = Path(__file__).resolve().parents[1]
            if base == ios:
                atlas = root / "Echo/Christmas/Flight/TownGeography.json"
                assert archive.read(base + atlas.name) == atlas.read_bytes()
                print("Bundled city atlas matches the checked-in geography")
            else:
                plates = list((root / "EchoWatch/Towns").glob("town-*.jpg"))
                assert len(plates) == 30
                for plate in plates:
                    assert archive.read(base + plate.name) == plate.read_bytes(), plate.name
                print("All 30 Watch maps match the current iPhone export")
        for word in (b'GoogleMobileAds',b'UserMessagingPlatform',b'GADApplicationIdentifier',b'com.sergiiziborov.Echo.removeAds',b'monetization-policy.json',b'echo.rating.iphone',b'echo.rating.watch',b'-minuteIntro',b'-minuteBook',b'-minutePage',b'-citySheet',b'-beforeSheet',b'-watchPlates',b'-sampleAlbum',b'-pauseMenu',b'-flightTrace',b'-santa',b'-colliders',b'FlightDemo'):
            assert word not in binary,word
        assert not any(x in info for x in ('SKAdNetworkItems','NSUserTrackingUsageDescription','GADApplicationIdentifier'))
        print(bundle,info['CFBundleShortVersionString'],info['CFBundleVersion'],info['DTSDKName'],info['MinimumOSVersion'],"EN + RU, 30 city miniatures, release binary checked")
    assert not any(part in n for n in names for part in ('GoogleMobileAds','UserMessagingPlatform','EchoLegacy','LegacyArt','StoreKit.storekit'))
    privacy=plistlib.loads(archive.read(ios+'PrivacyInfo.xcprivacy'))
    assert not privacy['NSPrivacyTracking']
    print('IPA',file.stat().st_size,'bytes',hashlib.sha256(file.read_bytes()).hexdigest())
