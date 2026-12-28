"""Inspect an exported, signed iOS IPA without contacting any services."""
import plistlib, sys, zipfile, hashlib
from pathlib import Path
file=Path(sys.argv[1])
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
        assert info["CFBundleShortVersionString"]=="2.0.0" and info["CFBundleVersion"]=="31"
        if base==watch: assert info["WKCompanionAppBundleIdentifier"]==app
        assert info.get("ITSAppUsesNonExemptEncryption") is False
        assert all(base+f"city{x:02}a.png" in names for x in range(1,31))
        for lang,display in (("en","Santa’s Time Loop"),("ru","Петля Санты")):
            assert plistlib.loads(archive.read(base+lang+".lproj/InfoPlist.strings"))["CFBundleDisplayName"]==display
        binary=archive.read(base+info["CFBundleExecutable"])
        for word in (b'GoogleMobileAds',b'UserMessagingPlatform',b'GADApplicationIdentifier',b'com.sergiiziborov.Echo.removeAds',b'monetization-policy.json',b'echo.rating.iphone',b'echo.rating.watch',b'-citySheet',b'-santa',b'-colliders',b'FlightDemo'):
            assert word not in binary,word
        assert not any(x in info for x in ('SKAdNetworkItems','NSUserTrackingUsageDescription','GADApplicationIdentifier'))
        print(bundle,info['CFBundleShortVersionString'],info['CFBundleVersion'],info['DTSDKName'],info['MinimumOSVersion'],"EN + RU, 30 city miniatures, release binary checked")
    assert not any(part in n for n in names for part in ('GoogleMobileAds','UserMessagingPlatform','EchoLegacy','LegacyArt','StoreKit.storekit'))
    privacy=plistlib.loads(archive.read(ios+'PrivacyInfo.xcprivacy'))
    assert not privacy['NSPrivacyTracking']
    print('IPA',file.stat().st_size,'bytes',hashlib.sha256(file.read_bytes()).hexdigest())
