#!/usr/bin/env python3
"""Writes the small Xcode project that signs the finished apps.

Usage: make_project.py <folder> <app id> <version> <number> <name>=<folder of its Runner.app> ...

It compiles nothing. Each target makes an empty app, and put_in_app.sh fills it with the
finished one before Xcode signs it. The first app gets the id <app id>.trial, the others
<app id>.trial.2 and so on, so that the real id stays free for the paid team.
"""

import pathlib
import sys
from xml.sax.saxutils import quoteattr

folder, app_id, version, number, *apps = sys.argv[1:]
project = pathlib.Path(folder) / "trial.xcodeproj"
schemes = project / "xcshareddata" / "xcschemes"
schemes.mkdir(parents=True, exist_ok=True)


def key(app: int, part: int) -> str:
    """An id inside the project file: 24 hexadecimal digits, always the same."""
    return f"A41{app:03d}{part:018d}"


def text(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def settings(id_: str, owner_name: str, values: dict[str, str]) -> str:
    lines = "".join(f"\t\t\t\t{k} = {text(v)};\n" for k, v in sorted(values.items()))
    return (
        f"\t\t{id_} /* Release, {owner_name} */ = {{\n\t\t\tisa = XCBuildConfiguration;\n"
        f"\t\t\tbuildSettings = {{\n{lines}\t\t\t}};\n\t\t\tname = Release;\n\t\t}};\n"
    )


def configurations(id_: str, configuration: str) -> str:
    return (
        f"\t\t{id_} = {{\n\t\t\tisa = XCConfigurationList;\n"
        f"\t\t\tbuildConfigurations = (\n\t\t\t\t{configuration},\n\t\t\t);\n"
        "\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;\n\t\t};\n"
    )


PROJECT, GROUP, PRODUCTS, RELEASE, LIST = (key(0, part) for part in range(1, 6))
objects = settings(
    RELEASE,
    "both apps",
    {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "ARCHS": "arm64",
        "CODE_SIGN_IDENTITY": "Apple Development",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": number,
        "DEBUG_INFORMATION_FORMAT": "dwarf",
        # put_in_app.sh reads the finished app beside the project.
        "ENABLE_USER_SCRIPT_SANDBOXING": "NO",
        "EXECUTABLE_NAME": "Runner",
        # Only so that Xcode has one. The finished app's own takes its place.
        "GENERATE_INFOPLIST_FILE": "YES",
        "IPHONEOS_DEPLOYMENT_TARGET": "16.0",
        "MARKETING_VERSION": version,
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "SDKROOT": "iphoneos",
        # Only real iPhones are offered, no simulator and no Mac.
        "SUPPORTED_PLATFORMS": "iphoneos",
        "SUPPORTS_MACCATALYST": "NO",
        "SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD": "NO",
        "SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD": "NO",
        "TARGETED_DEVICE_FAMILY": "1",
    },
)
objects += configurations(LIST, RELEASE)

targets, products = [], []
for place, app in enumerate(apps, start=1):
    name, _, source = app.partition("=")
    target, product, phase, release, list_ = (key(place, part) for part in range(1, 6))
    targets.append(target)
    products.append(product)
    objects += settings(
        release,
        name,
        {
            "PRODUCT_BUNDLE_IDENTIFIER": f"{app_id}.trial" + (f".{place}" if place > 1 else ""),
            "FINISHED_APP": f"$(SRCROOT)/{source}/Runner.app",
        },
    )
    objects += configurations(list_, release)
    objects += f"""\t\t{product} = {{
\t\t\tisa = PBXFileReference;
\t\t\texplicitFileType = wrapper.application;
\t\t\tincludeInIndex = 0;
\t\t\tpath = {text(name + ".app")};
\t\t\tsourceTree = BUILT_PRODUCTS_DIR;
\t\t}};
\t\t{phase} = {{
\t\t\tisa = PBXShellScriptBuildPhase;
\t\t\talwaysOutOfDate = 1;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\tinputPaths = (
\t\t\t\t"$(TARGET_BUILD_DIR)/$(INFOPLIST_PATH)",
\t\t\t);
\t\t\tname = "Put the finished app in";
\t\t\toutputPaths = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t\tshellPath = /bin/sh;
\t\t\tshellScript = "/bin/bash \\"$SRCROOT/tool/put_in_app.sh\\"\\n";
\t\t}};
\t\t{target} = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {list_};
\t\t\tbuildPhases = (
\t\t\t\t{phase},
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = {text(name)};
\t\t\tproductName = {text(name)};
\t\t\tproductReference = {product};
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
"""
    reference = f"""<BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target}"
            BuildableName = {quoteattr(name + ".app")}
            BlueprintName = {quoteattr(name)}
            ReferencedContainer = "container:trial.xcodeproj">
         </BuildableReference>"""
    # Without a debugger: a release build has nothing to show it, and starts sooner.
    (schemes / f"{name}.xcscheme").write_text(
        f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "2700" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "NO" buildForRunning = "YES" buildForProfiling = "NO" buildForArchiving = "NO" buildForAnalyzing = "NO">
         {reference}
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction
      buildConfiguration = "Release"
      selectedDebuggerIdentifier = ""
      selectedLauncherIdentifier = "Xcode.IDEFoundation.Launcher.PosixSpawn"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      allowLocationSimulation = "NO">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         {reference}
      </BuildableProductRunnable>
   </LaunchAction>
</Scheme>
""",
        encoding="utf-8",
    )


def listed(ids: list[str]) -> str:
    return "".join(f"\t\t\t\t{id_},\n" for id_ in ids)


objects += f"""\t\t{PRODUCTS} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{listed(products)}\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{GROUP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{PRODUCTS},
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{PROJECT} = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastUpgradeCheck = 2700;
\t\t\t}};
\t\t\tbuildConfigurationList = {LIST};
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {GROUP};
\t\t\tproductRefGroup = {PRODUCTS};
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
{listed(targets)}\t\t\t);
\t\t}};
"""
(project / "project.pbxproj").write_text(
    "// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 56;\n"
    f"\tobjects = {{\n{objects}\t}};\n\trootObject = {PROJECT};\n}}\n",
    encoding="utf-8",
)
