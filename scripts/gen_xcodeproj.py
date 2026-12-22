#!/usr/bin/env python3
"""Write OpenAlign.xcodeproj. Run from the repo root after adding or removing sources."""
import hashlib
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VERSION = "1.1"
BUILD = "6"


def uid(name: str) -> str:
    return hashlib.sha1(name.encode()).hexdigest()[:24].upper()


def files(pattern: str):
    return sorted(str(path.relative_to(ROOT)) for path in ROOT.glob(pattern) if path.is_file())


app_sources = files("OpenAlign/**/*.swift")
widget_sources = files("OpenAlign/Shared/*.swift") + files("OpenAlignWidgets/*.swift")
test_sources = files("OpenAlignTests/*.swift")
app_resources = [
    "OpenAlign/Assets.xcassets",
    "OpenAlign/PrivacyInfo.xcprivacy",
]
test_resources = files("OpenAlignTests/Fixtures/*")
project_files = [
    "OpenAlign/Info.plist",
    "OpenAlign/OpenAlign.entitlements",
    "OpenAlignWidgets/Info.plist",
    "OpenAlignWidgets/OpenAlignWidgets.entitlements",
]

all_paths = []
for group in (app_sources, widget_sources, test_sources, app_resources, test_resources, project_files):
    for path in group:
        if path not in all_paths:
            all_paths.append(path)


def file_ref(path: str) -> str:
    return uid("fileref:" + path)


def build_file(path: str, target: str) -> str:
    return uid(f"build:{target}:{path}")


def pbx_file(path: str) -> str:
    name = os.path.basename(path)
    ext = path.rsplit(".", 1)[-1]
    kinds = {
        "swift": "sourcecode.swift",
        "plist": "text.plist.xml",
        "entitlements": "text.plist.entitlements",
        "xcprivacy": "text.xml",
        "json": "text.json",
        "xcassets": "folder.assetcatalog",
    }
    kind = kinds.get(ext, "text")
    return (
        f"\t\t{file_ref(path)} /* {name} */ = {{isa = PBXFileReference; "
        f'lastKnownFileType = {kind}; path = "{name}"; sourceTree = "<group>"; }};'
    )


def source_build(path: str, target: str) -> str:
    name = os.path.basename(path)
    return (
        f"\t\t{build_file(path, target)} /* {name} in Sources */ = "
        f"{{isa = PBXBuildFile; fileRef = {file_ref(path)} /* {name} */; }};"
    )


def resource_build(path: str, target: str) -> str:
    name = os.path.basename(path)
    return (
        f"\t\t{build_file(path, target)} /* {name} in Resources */ = "
        f"{{isa = PBXBuildFile; fileRef = {file_ref(path)} /* {name} */; }};"
    )


APP = uid("target:app")
WIDGET = uid("target:widget")
TESTS = uid("target:tests")
PROJECT = uid("project")
WIDGET_PRODUCT = uid("product:widget")
APP_PRODUCT = uid("product:app")
TEST_PRODUCT = uid("product:tests")
EMBED = uid("phase:embed")
EMBED_FILE = uid("build:embed:widget")
PROXY = uid("proxy:widget")
DEP = uid("dep:widget")

phases = {
    "app-sources": uid("phase:app-sources"),
    "app-resources": uid("phase:app-resources"),
    "app-frameworks": uid("phase:app-frameworks"),
    "widget-sources": uid("phase:widget-sources"),
    "widget-resources": uid("phase:widget-resources"),
    "widget-frameworks": uid("phase:widget-frameworks"),
    "test-sources": uid("phase:test-sources"),
    "test-resources": uid("phase:test-resources"),
    "test-frameworks": uid("phase:test-frameworks"),
}
configs = {
    "proj-debug": uid("cfg:proj-debug"),
    "proj-release": uid("cfg:proj-release"),
    "app-debug": uid("cfg:app-debug"),
    "app-release": uid("cfg:app-release"),
    "widget-debug": uid("cfg:widget-debug"),
    "widget-release": uid("cfg:widget-release"),
    "test-debug": uid("cfg:test-debug"),
    "test-release": uid("cfg:test-release"),
}
lists = {
    "proj": uid("list:proj"),
    "app": uid("list:app"),
    "widget": uid("list:widget"),
    "test": uid("list:test"),
}


def group_for(directory: str, children: list[str]) -> str:
    name = os.path.basename(directory) if directory else "OpenAlign"
    body = ",\n".join(f"\t\t\t\t{child}" for child in children)
    return (
        f"\t\t{uid('group:' + directory)} /* {name} */ = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n{body}\n\t\t\t);\n"
        f"\t\t\tpath = {name if directory else '.'};\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )


# Build a directory tree of file refs.
tree: dict[str, list[str]] = {}
for path in all_paths:
    folder = str(Path(path).parent)
    tree.setdefault(folder, []).append(path)

directories = sorted(set(tree) | {str(Path(path).parent) for path in all_paths})
# Ensure parent directories exist in the tree.
for folder in list(directories):
    parent = str(Path(folder).parent)
    while parent not in (".", ""):
        tree.setdefault(parent, [])
        parent = str(Path(parent).parent)


def child_lines(folder: str) -> list[str]:
    items = []
    subdirs = sorted({path for path in tree if str(Path(path).parent) == folder and path != folder})
    for sub in subdirs:
        items.append(f"{uid('group:' + sub)} /* {os.path.basename(sub)} */")
    for path in sorted(tree.get(folder, [])):
        items.append(f"{file_ref(path)} /* {os.path.basename(path)} */")
    return items


group_blocks = []
for folder in sorted(tree):
    if folder in (".", ""):
        continue
    group_blocks.append(group_for(folder, child_lines(folder)))

main_children = child_lines("OpenAlign")
# Products group is separate. Root children are top folders plus products.
root_children = [
    f"{uid('group:OpenAlign')} /* OpenAlign */,",
    f"{uid('group:OpenAlignWidgets')} /* OpenAlignWidgets */,",
    f"{uid('group:OpenAlignTests')} /* OpenAlignTests */,",
    f"{uid('group:products')} /* Products */,",
]
root_group = (
    f"\t\t{uid('group:root')} = {{\n"
    f"\t\t\tisa = PBXGroup;\n"
    f"\t\t\tchildren = (\n" + "\n".join(f"\t\t\t\t{line}" for line in root_children) + "\n\t\t\t);\n"
    f"\t\t\tsourceTree = \"<group>\";\n"
    f"\t\t}};"
)
products = (
    f"\t\t{uid('group:products')} /* Products */ = {{\n"
    f"\t\t\tisa = PBXGroup;\n"
    f"\t\t\tchildren = (\n"
    f"\t\t\t\t{APP_PRODUCT} /* OpenAlign.app */,\n"
    f"\t\t\t\t{WIDGET_PRODUCT} /* OpenAlignWidgets.appex */,\n"
    f"\t\t\t\t{TEST_PRODUCT} /* OpenAlignTests.xctest */,\n"
    f"\t\t\t);\n"
    f"\t\t\tname = Products;\n"
    f"\t\t\tsourceTree = \"<group>\";\n"
    f"\t\t}};"
)

common_target = f"""
				CODE_SIGNING_ALLOWED = NO;
				CODE_SIGNING_REQUIRED = NO;
				CODE_SIGN_IDENTITY = "";
				CURRENT_PROJECT_VERSION = {BUILD};
				ENABLE_USER_SCRIPT_SANDBOXING = NO;
				IPHONEOS_DEPLOYMENT_TARGET = 18.0;
				MARKETING_VERSION = {VERSION};
				SDKROOT = iphoneos;
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
"""


def target_settings(debug: bool, extra: str) -> str:
    fmt = "dwarf" if debug else "dwarf-with-dsym"
    optimize = "YES" if debug else "NO"
    swift_opt = "-Onone" if debug else "-O"
    mode = "singlefile" if debug else "wholemodule"
    only = "YES" if debug else "NO"
    testability = "YES" if debug else "NO"
    return f"""
				DEBUG_INFORMATION_FORMAT = {fmt};
				ENABLE_TESTABILITY = {testability};
				MTL_ENABLE_DEBUG_INFO = {"INCLUDE_SOURCE" if debug else "NO"};
				ONLY_ACTIVE_ARCH = {only};
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = {"DEBUG" if debug else '""'};
				SWIFT_COMPILATION_MODE = {mode};
				SWIFT_OPTIMIZATION_LEVEL = "{swift_opt}";
				VALIDATE_PRODUCT = NO;
{common_target}{extra}
"""


app_extra = """
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				CODE_SIGN_ENTITLEMENTS = OpenAlign/OpenAlign.entitlements;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = OpenAlign/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks";
				PRODUCT_BUNDLE_IDENTIFIER = com.local.openalign;
				PRODUCT_NAME = OpenAlign;
"""
widget_extra = """
				CODE_SIGN_ENTITLEMENTS = OpenAlignWidgets/OpenAlignWidgets.entitlements;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = OpenAlignWidgets/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks";
				PRODUCT_BUNDLE_IDENTIFIER = com.local.openalign.widgets;
				PRODUCT_NAME = OpenAlignWidgets;
				SKIP_INSTALL = YES;
"""
test_extra = """
				BUNDLE_LOADER = "$(TEST_HOST)";
				GENERATE_INFOPLIST_FILE = YES;
				LD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks @loader_path/Frameworks";
				PRODUCT_BUNDLE_IDENTIFIER = com.local.openalign.tests;
				PRODUCT_NAME = OpenAlignTests;
				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/OpenAlign.app/OpenAlign";
"""

project_settings = """
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				COPY_PHASE_STRIP = NO;
				IPHONEOS_DEPLOYMENT_TARGET = 18.0;
				SDKROOT = iphoneos;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
"""

lines = []
w = lines.append
w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {};")
w("\tobjectVersion = 56;")
w("\tobjects = {")
w("/* Begin PBXBuildFile section */")
for path in app_sources:
    w(source_build(path, "app"))
for path in widget_sources:
    w(source_build(path, "widget"))
for path in test_sources:
    w(source_build(path, "tests"))
for path in app_resources:
    w(resource_build(path, "app"))
for path in test_resources:
    w(resource_build(path, "tests"))
w(
    f"\t\t{EMBED_FILE} /* OpenAlignWidgets.appex in Embed Foundation Extensions */ = "
    f"{{isa = PBXBuildFile; fileRef = {WIDGET_PRODUCT} /* OpenAlignWidgets.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};"
)
w("/* End PBXBuildFile section */")

w("/* Begin PBXContainerItemProxy section */")
w(
    f"\t\t{PROXY} /* PBXContainerItemProxy */ = {{isa = PBXContainerItemProxy; containerPortal = {PROJECT} /* Project object */; "
    f"proxyType = 1; remoteGlobalIDString = {WIDGET}; remoteInfo = OpenAlignWidgets; }};"
)
w("/* End PBXContainerItemProxy section */")

w("/* Begin PBXCopyFilesBuildPhase section */")
w(f"\t\t{EMBED} /* Embed Foundation Extensions */ = {{")
w("\t\t\tisa = PBXCopyFilesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tdstPath = \"\";")
w("\t\t\tdstSubfolderSpec = 13;")
w("\t\t\tfiles = (")
w(f"\t\t\t\t{EMBED_FILE} /* OpenAlignWidgets.appex in Embed Foundation Extensions */,")
w("\t\t\t);")
w("\t\t\tname = \"Embed Foundation Extensions\";")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXCopyFilesBuildPhase section */")

w("/* Begin PBXFileReference section */")
for path in all_paths:
    w(pbx_file(path))
w(f"\t\t{APP_PRODUCT} /* OpenAlign.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = OpenAlign.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
w(f"\t\t{WIDGET_PRODUCT} /* OpenAlignWidgets.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = OpenAlignWidgets.appex; sourceTree = BUILT_PRODUCTS_DIR; }};")
w(f"\t\t{TEST_PRODUCT} /* OpenAlignTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = OpenAlignTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
w("/* End PBXFileReference section */")

w("/* Begin PBXFrameworksBuildPhase section */")
for key, name in (
    ("app-frameworks", "app"),
    ("widget-frameworks", "widget"),
    ("test-frameworks", "tests"),
):
    w(f"\t\t{phases[key]} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
w("/* End PBXFrameworksBuildPhase section */")

w("/* Begin PBXGroup section */")
w(root_group)
w(products)
for block in group_blocks:
    w(block)
w("/* End PBXGroup section */")

w("/* Begin PBXNativeTarget section */")
w(f"\t\t{APP} /* OpenAlign */ = {{")
w("\t\t\tisa = PBXNativeTarget;")
w(f"\t\t\tbuildConfigurationList = {lists['app']} /* Build configuration list for PBXNativeTarget \"OpenAlign\" */;")
w("\t\t\tbuildPhases = (")
w(f"\t\t\t\t{phases['app-sources']} /* Sources */,")
w(f"\t\t\t\t{phases['app-frameworks']} /* Frameworks */,")
w(f"\t\t\t\t{phases['app-resources']} /* Resources */,")
w(f"\t\t\t\t{EMBED} /* Embed Foundation Extensions */,")
w("\t\t\t);")
w("\t\t\tbuildRules = ();")
w("\t\t\tdependencies = (")
w(f"\t\t\t\t{DEP} /* PBXTargetDependency */,")
w("\t\t\t);")
w("\t\t\tname = OpenAlign;")
w("\t\t\tproductName = OpenAlign;")
w(f"\t\t\tproductReference = {APP_PRODUCT} /* OpenAlign.app */;")
w("\t\t\tproductType = \"com.apple.product-type.application\";")
w("\t\t};")
w(f"\t\t{WIDGET} /* OpenAlignWidgets */ = {{")
w("\t\t\tisa = PBXNativeTarget;")
w(f"\t\t\tbuildConfigurationList = {lists['widget']} /* Build configuration list for PBXNativeTarget \"OpenAlignWidgets\" */;")
w("\t\t\tbuildPhases = (")
w(f"\t\t\t\t{phases['widget-sources']} /* Sources */,")
w(f"\t\t\t\t{phases['widget-frameworks']} /* Frameworks */,")
w(f"\t\t\t\t{phases['widget-resources']} /* Resources */,")
w("\t\t\t);")
w("\t\t\tbuildRules = ();")
w("\t\t\tdependencies = ();")
w("\t\t\tname = OpenAlignWidgets;")
w("\t\t\tproductName = OpenAlignWidgets;")
w(f"\t\t\tproductReference = {WIDGET_PRODUCT} /* OpenAlignWidgets.appex */;")
w("\t\t\tproductType = \"com.apple.product-type.app-extension\";")
w("\t\t};")
w(f"\t\t{TESTS} /* OpenAlignTests */ = {{")
w("\t\t\tisa = PBXNativeTarget;")
w(f"\t\t\tbuildConfigurationList = {lists['test']} /* Build configuration list for PBXNativeTarget \"OpenAlignTests\" */;")
w("\t\t\tbuildPhases = (")
w(f"\t\t\t\t{phases['test-sources']} /* Sources */,")
w(f"\t\t\t\t{phases['test-frameworks']} /* Frameworks */,")
w(f"\t\t\t\t{phases['test-resources']} /* Resources */,")
w("\t\t\t);")
w("\t\t\tbuildRules = ();")
w("\t\t\tdependencies = (")
w(f"\t\t\t\t{uid('dep:tests')} /* PBXTargetDependency */,")
w("\t\t\t);")
w("\t\t\tname = OpenAlignTests;")
w("\t\t\tproductName = OpenAlignTests;")
w(f"\t\t\tproductReference = {TEST_PRODUCT} /* OpenAlignTests.xctest */;")
w("\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";")
w("\t\t};")
w("/* End PBXNativeTarget section */")

w("/* Begin PBXProject section */")
w(f"\t\t{PROJECT} /* Project object */ = {{")
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {BuildIndependentTargetsInParallel = 1; LastUpgradeCheck = 1600; };")
w(f"\t\t\tbuildConfigurationList = {lists['proj']} /* Build configuration list for PBXProject \"OpenAlign\" */;")
w("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
w("\t\t\tdevelopmentRegion = en;")
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (en, Base);")
w(f"\t\t\tmainGroup = {uid('group:root')};")
w(f"\t\t\tproductRefGroup = {uid('group:products')} /* Products */;")
w("\t\t\tprojectDirPath = \"\";")
w("\t\t\tprojectRoot = \"\";")
w("\t\t\ttargets = (")
w(f"\t\t\t\t{APP} /* OpenAlign */,")
w(f"\t\t\t\t{WIDGET} /* OpenAlignWidgets */,")
w(f"\t\t\t\t{TESTS} /* OpenAlignTests */,")
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")

def sources_phase(phase_id: str, paths: list[str], target: str) -> None:
    w(f"\t\t{phase_id} /* Sources */ = {{")
    w("\t\t\tisa = PBXSourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    for path in paths:
        w(f"\t\t\t\t{build_file(path, target)} /* {os.path.basename(path)} in Sources */,")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")

def resources_phase(phase_id: str, paths: list[str], target: str) -> None:
    w(f"\t\t{phase_id} /* Resources */ = {{")
    w("\t\t\tisa = PBXResourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    for path in paths:
        w(f"\t\t\t\t{build_file(path, target)} /* {os.path.basename(path)} in Resources */,")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")

w("/* Begin PBXResourcesBuildPhase section */")
resources_phase(phases["app-resources"], app_resources, "app")
resources_phase(phases["widget-resources"], [], "widget")
resources_phase(phases["test-resources"], test_resources, "tests")
w("/* End PBXResourcesBuildPhase section */")

w("/* Begin PBXSourcesBuildPhase section */")
sources_phase(phases["app-sources"], app_sources, "app")
sources_phase(phases["widget-sources"], widget_sources, "widget")
sources_phase(phases["test-sources"], test_sources, "tests")
w("/* End PBXSourcesBuildPhase section */")

TEST_PROXY = uid("proxy:app")
w("/* Begin PBXTargetDependency section */")
w(f"\t\t{DEP} /* PBXTargetDependency */ = {{isa = PBXTargetDependency; target = {WIDGET} /* OpenAlignWidgets */; targetProxy = {PROXY} /* PBXContainerItemProxy */; }};")
w(f"\t\t{uid('dep:tests')} /* PBXTargetDependency */ = {{isa = PBXTargetDependency; target = {APP} /* OpenAlign */; targetProxy = {TEST_PROXY} /* PBXContainerItemProxy */; }};")
w("/* End PBXTargetDependency section */")
w("/* Begin extra proxy */")
w(
    f"\t\t{TEST_PROXY} /* PBXContainerItemProxy */ = {{isa = PBXContainerItemProxy; containerPortal = {PROJECT} /* Project object */; "
    f"proxyType = 1; remoteGlobalIDString = {APP}; remoteInfo = OpenAlign; }};"
)
w("/* End extra proxy */")

def config_block(cid: str, name: str, body: str) -> None:
    w(f"\t\t{cid} /* {name} */ = {{")
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    for line in body.strip("\n").splitlines():
        w("\t\t\t" + line)
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")

w("/* Begin XCBuildConfiguration section */")
config_block(configs["proj-debug"], "Debug", project_settings + "\n\t\t\t\tONLY_ACTIVE_ARCH = YES;")
config_block(configs["proj-release"], "Release", project_settings + "\n\t\t\t\tVALIDATE_PRODUCT = YES;")
config_block(configs["app-debug"], "Debug", target_settings(True, app_extra))
config_block(configs["app-release"], "Release", target_settings(False, app_extra))
config_block(configs["widget-debug"], "Debug", target_settings(True, widget_extra))
config_block(configs["widget-release"], "Release", target_settings(False, widget_extra))
config_block(configs["test-debug"], "Debug", target_settings(True, test_extra))
config_block(configs["test-release"], "Release", target_settings(False, test_extra))
w("/* End XCBuildConfiguration section */")

def list_block(lid: str, name: str, debug: str, release: str) -> None:
    w(f"\t\t{lid} /* {name} */ = {{")
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w(f"\t\t\t\t{debug} /* Debug */,")
    w(f"\t\t\t\t{release} /* Release */,")
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")

w("/* Begin XCConfigurationList section */")
list_block(lists["proj"], 'Build configuration list for PBXProject "OpenAlign"', configs["proj-debug"], configs["proj-release"])
list_block(lists["app"], 'Build configuration list for PBXNativeTarget "OpenAlign"', configs["app-debug"], configs["app-release"])
list_block(lists["widget"], 'Build configuration list for PBXNativeTarget "OpenAlignWidgets"', configs["widget-debug"], configs["widget-release"])
list_block(lists["test"], 'Build configuration list for PBXNativeTarget "OpenAlignTests"', configs["test-debug"], configs["test-release"])
w("/* End XCConfigurationList section */")
w("\t};")
w(f"\trootObject = {PROJECT} /* Project object */;")
w("}")

out = ROOT / "OpenAlign.xcodeproj"
out.mkdir(exist_ok=True)
(out / "project.pbxproj").write_text("\n".join(lines) + "\n")

scheme_dir = out / "xcshareddata" / "xcschemes"
scheme_dir.mkdir(parents=True, exist_ok=True)
scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{APP}"
               BuildableName = "OpenAlign.app"
               BlueprintName = "OpenAlign"
               ReferencedContainer = "container:OpenAlign.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "NO"
            buildForProfiling = "NO"
            buildForArchiving = "NO"
            buildForAnalyzing = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{TESTS}"
               BuildableName = "OpenAlignTests.xctest"
               BlueprintName = "OpenAlignTests"
               ReferencedContainer = "container:OpenAlign.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO"
            parallelizable = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{TESTS}"
               BuildableName = "OpenAlignTests.xctest"
               BlueprintName = "OpenAlignTests"
               ReferencedContainer = "container:OpenAlign.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{APP}"
            BuildableName = "OpenAlign.app"
            BlueprintName = "OpenAlign"
            ReferencedContainer = "container:OpenAlign.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{APP}"
            BuildableName = "OpenAlign.app"
            BlueprintName = "OpenAlign"
            ReferencedContainer = "container:OpenAlign.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
(scheme_dir / "OpenAlign.xcscheme").write_text(scheme)
print(f"Wrote {out / 'project.pbxproj'}")
print(f"App sources: {len(app_sources)} widget sources: {len(widget_sources)} tests: {len(test_sources)}")
