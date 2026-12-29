#!/usr/bin/env python3
"""Build CPV v1.2.0 mod + app and Camera Shake v1.11 (test, not published)."""
import os, shutil, subprocess, zipfile, json, sys

ROOT = os.path.dirname(os.path.abspath(__file__))
WS = os.path.dirname(ROOT)
VERSION = "1.2.0"
CAMERA_VERSION = "1.11"
BUNDLE_VERSION = "1.3.0"
JDK = os.path.join(WS, "uecs-vibracao-companion/toolchain/jdk-17.0.21.1+2/bin")
SDK = os.path.join(WS, "uecs-vibracao-companion/toolchain/sdk")
BT = os.path.join(SDK, "build-tools/34.0.0")
AJ = os.path.join(SDK, "platforms/android-34/android.jar")
KEYSTORE = os.environ.get("CPV_KEYSTORE",
    os.path.join(WS, "uecs-vibracao-companion/debug.keystore"))

def run(cmd):
    print("+", " ".join(cmd))
    env = dict(os.environ); env["JAVA_HOME"] = os.path.dirname(JDK)
    env["PATH"] = JDK + ":" + env.get("PATH", "")
    subprocess.run(cmd, check=True, env=env)

MOD_INFO = f"""name=CPV - Controller & Phone Vibration
id=CPV
description=Feel the game in your hands: damage, bites, gunshots, panic, scare, dying, falls and car crashes vibrate your PHONE or CONTROLLER with synced pulse designs (bite pulses until treated). Automatic destination by default: phone vibrates, controller only when recognised; both together is an option. Direct vibration through ZombieBuddy when possible, free CPV Android app as fallback. Enable vibration, intensity, destination, states and per-event toggles in Options > Mods > CPV. Requires ZombieBuddy. App: github.com/UncleEddycoolstuffs/CPV-Controller-Phone-Vibration/releases - Uncle Eddy Cool Stuffs (UECS), MIT.
poster=poster.png
icon=icon.png
author=Uncle Eddy Cool Stuffs (UECS)
versionMin=42.0
modversion={VERSION}
require=\\ZombieBuddy
javaJarFile=media/java/CPV.jar
javaPkgName=com.uecs.cpv
ZBVersionMin=2.3.4
"""

def build_jar():
    out = os.path.join(ROOT, "build/jar")
    shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
    stub = os.path.join(WS, "uecs-vibracao-integrada/stub/me/zed_0xff/zombie_buddy/Exposer.java")
    src = os.path.join(ROOT, "mod/java/com/uecs/cpv/CPVBridge.java")
    run([os.path.join(JDK, "javac"), "-encoding", "UTF-8", "-d", out, stub, src])
    jar = os.path.join(ROOT, "build/CPV.jar")
    with zipfile.ZipFile(jar, "w", zipfile.ZIP_DEFLATED) as z:
        for d, _, fs in os.walk(out):
            for f in fs:
                if f.endswith(".class") and "zombie_buddy" not in d:
                    z.write(os.path.join(d, f), os.path.relpath(os.path.join(d, f), out))
    return jar

def stage_mod(dest):
    """dest = folder that will contain media/, mod.info, poster, icon."""
    shutil.rmtree(dest, ignore_errors=True)
    shutil.copytree(os.path.join(ROOT, "mod/CPV/media"), os.path.join(dest, "media"))
    os.makedirs(os.path.join(dest, "media/java"), exist_ok=True)
    shutil.copy(build_jar(), os.path.join(dest, "media/java/CPV.jar"))
    open(os.path.join(dest, "mod.info"), "w").write(MOD_INFO)
    shutil.copy(os.path.join(ROOT, "assets/poster.png"), os.path.join(dest, "poster.png"))
    shutil.copy(os.path.join(ROOT, "assets/icon.png"), os.path.join(dest, "icon.png"))

def zip_tree(src_root, arc_prefix, out_zip):
    with zipfile.ZipFile(out_zip, "w", zipfile.ZIP_DEFLATED) as z:
        for d, _, fs in os.walk(src_root):
            for f in sorted(fs):
                p = os.path.join(d, f)
                z.write(p, os.path.join(arc_prefix, os.path.relpath(p, src_root)))
    print(out_zip, os.path.getsize(out_zip))

def build_mod():
    rel = os.path.join(ROOT, "releases"); os.makedirs(rel, exist_ok=True)
    stage = os.path.join(ROOT, "build/mod-import/mods/CPV")
    stage_mod(stage)
    for build in ("42", "42.20", "42.23"):
        stage_mod(os.path.join(stage, build))
    open(os.path.join(stage, "README.txt"), "w").write(
        "CPV - Controller & Phone Vibration v%s\n"
        "Enable ZombieBuddy + CPV. Automatic destination by default: phone\n"
        "vibrates, controller only when recognised; both together is an\n"
        "option in Options > Mods > CPV. Direct vibration through\n"
        "ZombieBuddy when possible; CPV Android app is the fallback.\n"
        "App download:\n"
        "https://github.com/UncleEddycoolstuffs/CPV-Controller-Phone-Vibration/releases\n"
        "MIT License, Uncle Eddy Cool Stuffs (UECS).\n" % VERSION)
    zip_tree(os.path.join(ROOT, "build/mod-import"), "",
             os.path.join(rel, f"CPV-v{VERSION}-import.zip"))
    # Workshop package: one item folder with Contents/, preview.png, workshop.txt
    item = os.path.join(ROOT, "build/workshop/CPV-Controller-Phone-Vibration")
    shutil.rmtree(os.path.join(ROOT, "build/workshop"), ignore_errors=True)
    stage_mod(os.path.join(item, "Contents/mods/CPV"))
    for build in ("42", "42.20", "42.23"):
        stage_mod(os.path.join(item, "Contents/mods/CPV", build))
    shutil.copy(os.path.join(ROOT, "assets/preview.png"), os.path.join(item, "preview.png"))
    open(os.path.join(item, "workshop.txt"), "w").write(
        "version=1\n"
        "title=CPV - Controller & Phone Vibration\n"
        "description=Feel Project Zomboid in your hands. Damage, bites, gunshots, "
        "panic heartbeat, falls and car crashes vibrate your phone OR your "
        "controller through the free CPV Android companion app (you choose in "
        "the app). Global maximum intensity ceiling and per-event toggles in "
        "Options > Mods > CPV. English / Portugues by system language. "
        "Requires ZombieBuddy and the CPV app: "
        "github.com/UncleEddycoolstuffs/CPV-Controller-Phone-Vibration/releases "
        "Open source (MIT) by Uncle Eddy Cool Stuffs (UECS).\n"
        "tags=Build 42;Interface\n"
        "visibility=public\n")
    zip_tree(os.path.join(ROOT, "build/workshop"), "",
             os.path.join(rel, f"CPV-v{VERSION}-workshop.zip"))

def build_apk():
    app = os.path.join(ROOT, "app"); ob = os.path.join(ROOT, "build/apk")
    shutil.rmtree(ob, ignore_errors=True)
    os.makedirs(os.path.join(ob, "classes")); os.makedirs(os.path.join(ob, "dex"))
    run([os.path.join(BT, "aapt2"), "compile", "--dir",
         os.path.join(app, "src/main/res"), "-o", os.path.join(ob, "res.zip")])
    run([os.path.join(BT, "aapt2"), "link", "-o", os.path.join(ob, "base.apk"),
         "-I", AJ, "--manifest", os.path.join(app, "src/main/AndroidManifest.xml"),
         "--min-sdk-version", "26", "--target-sdk-version", "34",
         "--version-code", "120", "--version-name", VERSION,
         os.path.join(ob, "res.zip")])
    javas = []
    for d, _, fs in os.walk(os.path.join(app, "src/main/java")):
        javas += [os.path.join(d, f) for f in fs if f.endswith(".java")]
    run([os.path.join(JDK, "javac"), "-source", "17", "-target", "17",
         "-encoding", "UTF-8", "-cp", AJ, "-d", os.path.join(ob, "classes")] + javas)
    cls = []
    for d, _, fs in os.walk(os.path.join(ob, "classes")):
        cls += [os.path.join(d, f) for f in fs if f.endswith(".class")]
    run([os.path.join(BT, "d8"), "--lib", AJ, "--min-api", "26",
         "--output", os.path.join(ob, "dex")] + cls)
    with zipfile.ZipFile(os.path.join(ob, "base.apk"), "a") as z:
        z.write(os.path.join(ob, "dex/classes.dex"), "classes.dex")
    run([os.path.join(BT, "zipalign"), "-f", "4",
         os.path.join(ob, "base.apk"), os.path.join(ob, "aligned.apk")])
    apk = os.path.join(ROOT, "releases", f"CPV-v{VERSION}.apk")
    run([os.path.join(BT, "apksigner"), "sign", "--ks", KEYSTORE,
         "--ks-pass", "pass:android", "--key-pass", "pass:android",
         "--out", apk, os.path.join(ob, "aligned.apk")])
    run([os.path.join(BT, "apksigner"), "verify", apk])
    run([os.path.join(BT, "aapt2"), "dump", "badging", apk])
    print(apk, os.path.getsize(apk))

def build_camera():
    rel = os.path.join(ROOT, "releases"); os.makedirs(rel, exist_ok=True)
    src = os.path.join(ROOT, "complementary")
    out = os.path.join(rel, f"UECS-Camera-Shake-v{CAMERA_VERSION}-import.zip")
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for d, _, fs in os.walk(os.path.join(src, "UECSCameraTremendo")):
            for f in sorted(fs):
                pth = os.path.join(d, f)
                z.write(pth, os.path.join("mods", os.path.relpath(pth, src)))
    print(out, os.path.getsize(out))
    return out

def build_complete():
    rel = os.path.join(ROOT, "releases")
    folder = f"CPV-v{BUNDLE_VERSION}-complete"
    out = os.path.join(rel, folder + ".zip")
    install = (
        "CPV v%s complete (TEST build, not published yet)\n"
        "What it does: CPV vibration mod + UECS Camera Shake + CPV Android app.\n"
        "Camera and vibration pulse together with the same designs: bite\n"
        "pulses until treated, panic, scare fading away, dying pulses closer\n"
        "and stronger. Automatic destination: phone vibrates, controller\n"
        "only when recognised; both together is an option.\n"
        "How: enable ZombieBuddy + CPV + UECS - Camera Shake in Zomdroid,\n"
        "disable old/personal vibration mods and XZA. Install/open the CPV\n"
        "app as fallback. Green gamepad left of centre + green screen right\n"
        "of centre on start means both are on.\n"
        "---\n"
        "CPV v%s completo (build de TESTE, ainda nao publicado)\n"
        "O que faz: mod CPV + Camera Shake + app CPV. Camera e vibracao\n"
        "pulsam juntas nos mesmos desenhos. Destino automatico: celular\n"
        "vibra, controle so quando reconhecido; os dois juntos e opcao.\n"
        "Como: ativar ZombieBuddy + CPV + UECS - Camera Shake, desativar\n"
        "mods antigos/pessoais e XZA. Instalar/abrir o app CPV de reserva.\n"
        % (BUNDLE_VERSION, BUNDLE_VERSION))
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        z.write(os.path.join(rel, f"CPV-v{VERSION}-import.zip"),
                f"{folder}/CPV-v{VERSION}-import.zip")
        z.write(os.path.join(rel, f"CPV-v{VERSION}.apk"),
                f"{folder}/CPV-v{VERSION}.apk")
        z.write(os.path.join(rel, f"UECS-Camera-Shake-v{CAMERA_VERSION}-import.zip"),
                f"{folder}/UECS-Camera-Shake-v{CAMERA_VERSION}-import.zip")
        z.write(os.path.join(ROOT, "README.md"), f"{folder}/README.md")
        z.write(os.path.join(ROOT, "LICENSE"), f"{folder}/LICENSE")
        z.writestr(f"{folder}/INSTALL-EN-PT.txt", install)
    print(out, os.path.getsize(out))
    return out

if __name__ == "__main__":
    # validate translations + lua compile when lupa is available
    for lang in ("EN", "PTBR"):
        p = os.path.join(ROOT, f"mod/CPV/media/lua/shared/Translate/{lang}/UI.json")
        json.load(open(p, encoding="utf-8")); print(lang, "UI.json OK")
    try:
        from lupa import LuaRuntime
        LuaRuntime().compile(open(os.path.join(
            ROOT, "mod/CPV/media/lua/client/CPV/CPV.lua"), encoding="utf-8").read())
        print("CPV.lua compile OK")
    except ImportError:
        print("lupa unavailable: Lua not machine-checked")
    build_mod()
    build_camera()
    if "--mod-only" not in sys.argv:
        build_apk()
        build_complete()
