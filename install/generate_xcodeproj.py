#!/usr/bin/env python3
"""生成可直接用 Xcode 打开的 LotusPlayer.xcodeproj（无需 macOS / XcodeGen）。

用法:
    python3 install/generate_xcodeproj.py            # 生成/覆盖工程文件
    python3 install/generate_xcodeproj.py --check    # 只校验现有工程，不写入

特点:
  - 纯标准库，Windows / macOS / Linux 均可运行
  - 依据文件内容生成稳定 UUID，重复运行结果一致（幂等）
  - 自动扫描 App.swift、Sources/**/*.swift、Tests/**/*.swift 与 Resources/ 下资源
  - 签名设置保持 CODE_SIGN_STYLE=Automatic 且不写 DEVELOPMENT_TEAM，
    由使用者在 Xcode 的 Signing & Capabilities 或命令行自行提供

注意: 新增/删除 Swift 文件或资源后重跑本脚本即可；不要同时跑 `xcodegen generate`，
      两者都会写同一个 .xcodeproj，后者会覆盖本脚本的输出。
"""
from __future__ import annotations

import hashlib
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
IOS = ROOT / "ios"
PROJ_DIR = IOS / "LotusPlayer.xcodeproj"

APP_NAME = "LotusPlayer"
TEST_NAME = "LotusPlayerTests"
BUNDLE_ID = "com.example.lotusplayer"
TEST_BUNDLE_ID = BUNDLE_ID + ".tests"

SWIFT_SUFFIX = {".swift"}
RESOURCE_SUFFIX = {".m3u", ".m3u8", ".xcprivacy", ".png", ".json"}
ASSET_CATALOG = ".xcassets"
LANG_DIR = re.compile(r"^[A-Za-z0-9_-]+\.lproj$")


def uid(key: str) -> str:
    """由稳定 key 生成 24 位大写 hex，Xcode 对象 ID 标准长度。"""
    return hashlib.md5(("LotusPlayer/" + key).encode("utf-8")).hexdigest()[:24].upper()


def q(value: str) -> str:
    """OpenStep plist 字符串：安全字符集不加引号，其余加双引号。"""
    if value and re.fullmatch(r"[A-Za-z0-9_./+-]+", value):
        return value
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


class Project:
    def __init__(self) -> None:
        self.sections: dict[str, list[str]] = {}
        self.ids: set[str] = set()

    def add(self, section: str, key: str, body: str, comment: str = "") -> str:
        ident = uid(key)
        if ident in self.ids:
            raise RuntimeError(f"UUID 冲突: {key}")
        self.ids.add(ident)
        head = f"\t\t{ident}"
        if comment:
            head += f" /* {comment} */"
        self.sections.setdefault(section, []).append(f"{head} = {body};")
        return ident

    def render(self) -> str:
        order = [
            "PBXBuildFile", "PBXContainerItemProxy", "PBXFileReference",
            "PBXFrameworksBuildPhase", "PBXGroup", "PBXNativeTarget", "PBXProject",
            "PBXResourcesBuildPhase", "PBXSourcesBuildPhase", "PBXTargetDependency",
            "PBXVariantGroup", "XCBuildConfiguration", "XCConfigurationList",
        ]
        out = ["// !$*UTF8*$!", "{", "\tarchiveVersion = 1;", "\tclasses = {", "\t};",
               "\tobjectVersion = 56;", "\tobjects = {", ""]
        for section in order:
            out.append(f"/* Begin {section} section */")
            out.extend(self.sections.get(section, []))
            out.append(f"/* End {section} section */")
            out.append("")
        out.append("\t};")
        out.append(f"\trootObject = {uid('project')} /* Project object */;")
        out.append("}")
        return "\n".join(out) + "\n"


def file_type(path: pathlib.Path) -> str:
    suffix = path.suffix
    if suffix == ".swift":
        return "sourcecode.swift"
    if suffix == ".plist":
        return "text.plist.xml"
    if suffix == ".xcprivacy":
        return "text.plist.xml"
    if suffix == ".strings":
        return "text.plist.strings"
    if suffix == ".m3u" or suffix == ".m3u8":
        return "text"
    if suffix == ".json":
        return "text.json"
    if suffix == ".png":
        return "image.png"
    if suffix == ".md":
        return "net.daringfireball.markdown"
    return "file"


def block(fields: list[tuple[str, str]]) -> str:
    """单行对象体：{isa = X; key = value; };"""
    return "{isa = " + fields[0][1] + "; " + "".join(
        f"{k} = {v}; " for k, v in fields[1:]
    ) + "}"


def multiline(isa: str, fields: list[str]) -> str:
    inner = "\n".join("\t\t\t" + f for f in fields)
    return "{\n\t\t\tisa = " + isa + ";\n" + inner + "\n\t\t}"


def collect() -> tuple[list[pathlib.Path], list[pathlib.Path], list[pathlib.Path]]:
    app_swift = [IOS / "App.swift"] + sorted((IOS / "Sources").rglob("*.swift"))
    test_swift = sorted((IOS / "Tests").rglob("*.swift"))
    resources = []
    for p in sorted((IOS / "Resources").rglob("*")):
        if p.is_dir():
            continue
        # .xcassets 与 .lproj 作为整体/变体组处理，内部文件不单独引用
        if any(part.endswith(ASSET_CATALOG) for part in p.parts):
            continue
        if any(LANG_DIR.match(part) for part in p.parts):
            continue
        if p.suffix in RESOURCE_SUFFIX or p.name.endswith(".xcprivacy"):
            resources.append(p)
    return app_swift, test_swift, resources


def build_project() -> tuple[str, dict]:
    p = Project()
    app_swift, test_swift, resources = collect()

    # ---------- 文件引用 ----------
    for f in app_swift + test_swift + resources:
        rel = f.relative_to(IOS).as_posix()
        p.add("PBXFileReference", "ref:" + rel,
              block([("isa", "PBXFileReference"),
                     ("lastKnownFileType", q(file_type(f))),
                     ("path", q(f.name)),
                     ("sourceTree", q("<group>"))]),
              f.name)

    info_ref = p.add("PBXFileReference", "ref:Info.plist",
                     block([("isa", "PBXFileReference"),
                            ("lastKnownFileType", q("text.plist.xml")),
                            ("path", q("Info.plist")),
                            ("sourceTree", q("<group>"))]),
                     "Info.plist")

    catalog_ref = p.add("PBXFileReference", "ref:Assets.xcassets",
                        block([("isa", "PBXFileReference"),
                               ("lastKnownFileType", q("folder.assetcatalog")),
                               ("path", q("Assets.xcassets")),
                               ("sourceTree", q("<group>"))]),
                        "Assets.xcassets")

    # 本地化变体组：Resources/zh-Hans.lproj/Localizable.strings + en.lproj
    variant_children = []
    for lang in ("zh-Hans", "en"):
        path = IOS / "Resources" / f"{lang}.lproj" / "Localizable.strings"
        if not path.exists():
            continue
        variant_children.append(
            (p.add("PBXFileReference", "ref:variant:" + lang,
                   block([("isa", "PBXFileReference"),
                          ("lastKnownFileType", q("text.plist.strings")),
                          ("name", q(lang)),
                          ("path", q(f"{lang}.lproj/Localizable.strings")),
                          ("sourceTree", q("<group>"))]),
                   lang), lang)
        )
    variant_ref = p.add("PBXVariantGroup", "variant:Localizable.strings",
                        multiline("PBXVariantGroup", [
                            "children = (",
                            *[f"\t{i} /* {lang} */," for i, lang in variant_children],
                            ");",
                            "name = Localizable.strings;",
                            'sourceTree = "<group>";',
                        ]),
                        "Localizable.strings")

    app_product = p.add("PBXFileReference", "product:app",
                        block([("isa", "PBXFileReference"),
                               ("explicitFileType", q("wrapper.application")),
                               ("includeInIndex", "0"),
                               ("path", q(APP_NAME + ".app")),
                               ("sourceTree", "BUILT_PRODUCTS_DIR")]),
                        APP_NAME + ".app")
    test_product = p.add("PBXFileReference", "product:tests",
                         block([("isa", "PBXFileReference"),
                                ("explicitFileType", q("wrapper.cfbundle")),
                                ("includeInIndex", "0"),
                                ("path", q(TEST_NAME + ".xctest")),
                                ("sourceTree", "BUILT_PRODUCTS_DIR")]),
                         TEST_NAME + ".xctest")

    # ---------- 组结构 ----------
    def child_line(ident: str, comment: str) -> str:
        return f"\t\t\t{ident} /* {comment} */,"

    def make_group(key: str, path: str | None, children: list[tuple[str, str]]) -> str:
        fields_body = [child_line(i, c) for i, c in children]
        body = "{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n" + \
               "\n".join("\t" + l for l in fields_body) + "\n\t\t\t);\n"
        if path:
            body += f"\t\t\tpath = {q(path)};\n"
        body += '\t\t\tsourceTree = "<group>";\n\t\t}'
        return p.add("PBXGroup", key, body, path or key.split(":")[-1])

    def tree(root: pathlib.Path, prefix: str) -> list[tuple[str, str]]:
        out = []
        for item in sorted(root.iterdir(), key=lambda x: (x.is_file(), x.name)):
            if item.is_dir():
                if item.name.endswith(ASSET_CATALOG) or LANG_DIR.match(item.name):
                    continue
                subs = tree(item, prefix + item.name + "/")
                if subs:
                    out.append((make_group("group:" + prefix + item.name, item.name, subs), item.name))
            else:
                rel = item.relative_to(IOS).as_posix()
                if rel.endswith(".swift") and (rel.startswith("Sources/") or rel == "App.swift"
                                               or rel.startswith("Tests/")):
                    out.append((uid("ref:" + rel), item.name))
                elif rel.startswith("Resources/") and item.suffix in RESOURCE_SUFFIX:
                    out.append((uid("ref:" + rel), item.name))
        return out

    sources_children = tree(IOS / "Sources", "Sources/")
    sources_group = make_group("group:Sources", "Sources", sources_children)
    tests_children = tree(IOS / "Tests", "Tests/")
    tests_group = make_group("group:Tests", "Tests", tests_children)
    resources_children = tree(IOS / "Resources", "Resources/")
    resources_children += [(catalog_ref, "Assets.xcassets"), (variant_ref, "Localizable.strings")]
    resources_group = make_group("group:Resources", "Resources", resources_children)
    products_group = make_group("group:Products", None,
                                [(app_product, APP_NAME + ".app"),
                                 (test_product, TEST_NAME + ".xctest")])

    main_group = make_group("group:main", None, [
        (uid("ref:App.swift"), "App.swift"),
        (sources_group, "Sources"),
        (resources_group, "Resources"),
        (tests_group, "Tests"),
        (info_ref, "Info.plist"),
        (products_group, "Products"),
    ])

    # ---------- Build files / phases ----------
    def build_file(f: pathlib.Path) -> str:
        rel = f.relative_to(IOS).as_posix()
        return p.add("PBXBuildFile", "build:" + rel,
                     block([("isa", "PBXBuildFile"),
                            ("fileRef", uid("ref:" + rel))]),
                     f.name + " in Sources")

    def resource_file(ident: str, comment: str) -> str:
        return p.add("PBXBuildFile", "res:" + ident,
                     block([("isa", "PBXBuildFile"), ("fileRef", ident)]),
                     comment + " in Resources")

    app_sources_phase = p.add("PBXSourcesBuildPhase", "phase:sources:app",
                              multiline("PBXSourcesBuildPhase", [
                                  "buildActionMask = 2147483647;", "files = (",
                                  *[f"\t{build_file(f)} /* {f.name} in Sources */," for f in app_swift],
                                  ");", "runOnlyForDeploymentPostprocessing = 0;",
                              ]), "Sources")
    test_sources_phase = p.add("PBXSourcesBuildPhase", "phase:sources:test",
                               multiline("PBXSourcesBuildPhase", [
                                   "buildActionMask = 2147483647;", "files = (",
                                   *[f"\t{build_file(f)} /* {f.name} in Sources */," for f in test_swift],
                                   ");", "runOnlyForDeploymentPostprocessing = 0;",
                               ]), "Sources")
    p.add("PBXFrameworksBuildPhase", "phase:frameworks:app",
          multiline("PBXFrameworksBuildPhase", [
              "buildActionMask = 2147483647;", "files = (", ");",
              "runOnlyForDeploymentPostprocessing = 0;",
          ]), "Frameworks")
    p.add("PBXFrameworksBuildPhase", "phase:frameworks:test",
          multiline("PBXFrameworksBuildPhase", [
              "buildActionMask = 2147483647;", "files = (", ");",
              "runOnlyForDeploymentPostprocessing = 0;",
          ]), "Frameworks")

    res_ids = [resource_file(uid("ref:" + f.relative_to(IOS).as_posix()), f.name) for f in resources]
    res_ids += [resource_file(catalog_ref, "Assets.xcassets"),
                resource_file(variant_ref, "Localizable.strings")]
    app_resources_phase = p.add("PBXResourcesBuildPhase", "phase:resources:app",
                                multiline("PBXResourcesBuildPhase", [
                                    "buildActionMask = 2147483647;", "files = (",
                                    *[f"\t{i}," for i in res_ids],
                                    ");", "runOnlyForDeploymentPostprocessing = 0;",
                                ]), "Resources")
    p.add("PBXResourcesBuildPhase", "phase:resources:test",
          multiline("PBXResourcesBuildPhase", [
              "buildActionMask = 2147483647;", "files = (", ");",
              "runOnlyForDeploymentPostprocessing = 0;",
          ]), "Resources")

    # ---------- 构建配置 ----------
    common_project = {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "CLANG_ENABLE_MODULES": "YES",
        "CLANG_ENABLE_OBJC_ARC": "YES",
        "CODE_SIGN_STYLE": "Automatic",
        "CURRENT_PROJECT_VERSION": "1",
        "ENABLE_STRICT_OBJC_MSGSEND": "YES",
        "GCC_C_LANGUAGE_STANDARD": "gnu17",
        "IPHONEOS_DEPLOYMENT_TARGET": "16.0",
        "MARKETING_VERSION": "1.0.0",
        "MTL_ENABLE_DEBUG_INFO": "NO",
        "SDKROOT": "iphoneos",
        "SWIFT_VERSION": "5.9",
        "TARGETED_DEVICE_FAMILY": '"1,2"',
    }
    common_debug = {
        "DEBUG_INFORMATION_FORMAT": "dwarf",
        "ENABLE_TESTABILITY": "YES",
        "GCC_OPTIMIZATION_LEVEL": "0",
        "GCC_PREPROCESSOR_DEFINITIONS": '"DEBUG=1"',
        "ONLY_ACTIVE_ARCH": "YES",
        "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
        "SWIFT_OPTIMIZATION_LEVEL": '"-Onone"',
        "GCC_DYNAMIC_NO_PIC": "NO",
        "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
    }
    common_release = {
        "DEBUG_INFORMATION_FORMAT": '"dwarf-with-dsym"',
        "ENABLE_NS_ASSERTIONS": "NO",
        "SWIFT_COMPILATION_MODE": "wholemodule",
        "SWIFT_OPTIMIZATION_LEVEL": '"-O"',
        "VALIDATE_PRODUCT": "YES",
    }
    app_settings = {
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
        "CODE_SIGN_STYLE": "Automatic",
        "ENABLE_PREVIEWS": "YES",
        "GENERATE_INFOPLIST_FILE": "NO",
        "INFOPLIST_FILE": "Info.plist",
        "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID,
        "PRODUCT_NAME": '"$(TARGET_NAME)"',
        "SWIFT_EMIT_LOC_STRINGS": "YES",
    }
    test_settings = {
        "BUNDLE_LOADER": '"$(TEST_HOST)"',
        "CODE_SIGN_STYLE": "Automatic",
        "GENERATE_INFOPLIST_FILE": "YES",
        "PRODUCT_BUNDLE_IDENTIFIER": TEST_BUNDLE_ID,
        "PRODUCT_NAME": '"$(TARGET_NAME)"',
        "TEST_HOST": '"$(BUILT_PRODUCTS_DIR)/LotusPlayer.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/LotusPlayer"',
        "SWIFT_EMIT_LOC_STRINGS": "NO",
    }

    def conf(key: str, name: str, settings: dict[str, str]) -> str:
        lines = [f"\t\t\t\t{k} = {v};" for k, v in sorted(settings.items())]
        body = ("{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {\n"
                + "\n".join(lines) + "\n\t\t\t};\n"
                + f"\t\t\tname = {name};\n\t\t}}")
        return p.add("XCBuildConfiguration", key, body, name)

    def conf_list(key: str, debug: str, release: str) -> str:
        return p.add("XCConfigurationList", key,
                     multiline("XCConfigurationList", [
                         f"buildConfigurations = (\n\t\t\t\t{debug} /* Debug */,\n"
                         f"\t\t\t\t{release} /* Release */,\n\t\t\t);",
                         "defaultConfigurationIsVisible = 0;",
                         "defaultConfigurationName = Release;",
                     ]), "Build configuration list")

    proj_debug = conf("conf:project:Debug", "Debug", {**common_project, **common_debug})
    proj_release = conf("conf:project:Release", "Release", {**common_project, **common_release})
    proj_list = conf_list("list:project", proj_debug, proj_release)
    app_debug = conf("conf:app:Debug", "Debug", {**app_settings, **common_debug})
    app_release = conf("conf:app:Release", "Release", {**app_settings, **common_release})
    app_list = conf_list("list:app", app_debug, app_release)
    test_debug = conf("conf:test:Debug", "Debug", {**test_settings, **common_debug})
    test_release = conf("conf:test:Release", "Release", {**test_settings, **common_release})
    test_list = conf_list("list:test", test_debug, test_release)

    # ---------- Targets / dependencies / project ----------
    app_target = p.add("PBXNativeTarget", "target:app",
                       multiline("PBXNativeTarget", [
                           f"buildConfigurationList = {app_list};",
                           "buildPhases = (\n"
                           f"\t\t\t\t{uid('phase:sources:app')} /* Sources */,\n"
                           f"\t\t\t\t{uid('phase:frameworks:app')} /* Frameworks */,\n"
                           f"\t\t\t\t{uid('phase:resources:app')} /* Resources */,\n"
                           "\t\t\t);",
                           "buildRules = (\n\t\t\t);",
                           "dependencies = (\n\t\t\t);",
                           f"name = {APP_NAME};",
                           f"productName = {APP_NAME};",
                           f"productReference = {app_product};",
                           'productType = "com.apple.product-type.application";',
                       ]), APP_NAME)

    proxy = p.add("PBXContainerItemProxy", "proxy:app",
                  multiline("PBXContainerItemProxy", [
                      f"containerPortal = {uid('project')} /* Project object */;",
                      "proxyType = 1;",
                      f"remoteGlobalIDString = {app_target};",
                      f"remoteInfo = {APP_NAME};",
                  ]), "PBXContainerItemProxy")
    dep = p.add("PBXTargetDependency", "dep:test-app",
                multiline("PBXTargetDependency", [
                    f"target = {app_target} /* {APP_NAME} */;",
                    f"targetProxy = {proxy};",
                ]), "PBXTargetDependency")

    test_target = p.add("PBXNativeTarget", "target:test",
                        multiline("PBXNativeTarget", [
                            f"buildConfigurationList = {test_list};",
                            "buildPhases = (\n"
                            f"\t\t\t\t{uid('phase:sources:test')} /* Sources */,\n"
                            f"\t\t\t\t{uid('phase:frameworks:test')} /* Frameworks */,\n"
                            f"\t\t\t\t{uid('phase:resources:test')} /* Resources */,\n"
                            "\t\t\t);",
                            "buildRules = (\n\t\t\t);",
                            f"dependencies = (\n\t\t\t\t{dep} /* PBXTargetDependency */,\n\t\t\t);",
                            f"name = {TEST_NAME};",
                            f"productName = {TEST_NAME};",
                            f"productReference = {test_product};",
                            'productType = "com.apple.product-type.bundle.unit-test";',
                        ]), TEST_NAME)

    p.add("PBXProject", "project",
          multiline("PBXProject", [
              "attributes = {",
              "\tBuildIndependentTargetsInParallel = 1;",
              "\tLastSwiftUpdateCheck = 1500;",
              "\tLastUpgradeCheck = 1500;",
              "\tTargetAttributes = {",
              f"\t\t{app_target} = {{",
              "\t\t\tCreatedOnToolsVersion = 15.0;",
              "\t\t};",
              f"\t\t{test_target} = {{",
              "\t\t\tCreatedOnToolsVersion = 15.0;",
              f"\t\t\tTestTargetID = {app_target};",
              "\t\t};",
              "\t};",
              "};",
              f"buildConfigurationList = {proj_list};",
              'compatibilityVersion = "Xcode 14.0";',
              "developmentRegion = en;",
              "hasScannedForEncodings = 0;",
              'knownRegions = (\n\t\t\ten,\n\t\t\tBase,\n\t\t\t"zh-Hans",\n\t\t);',
              f"mainGroup = {main_group};",
              f"productRefGroup = {products_group};",
              'projectDirPath = "";',
              'projectRoot = "";',
              f"targets = (\n\t\t\t{app_target} /* {APP_NAME} */,\n"
              f"\t\t\t{test_target} /* {TEST_NAME} */,\n\t\t);",
          ]), "Project object")

    return p.render(), {
        "app_target": app_target,
        "test_target": test_target,
        "swift_files": len(app_swift) + len(test_swift),
        "resources": len(res_ids),
        "objects": len(p.ids),
    }


SCHEME = """<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion="1500"
   version="1.7">
   <BuildAction
      parallelizeBuildables="YES"
      buildImplicitDependencies="YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting="YES"
            buildForRunning="YES"
            buildForProfiling="YES"
            buildForArchiving="YES"
            buildForAnalyzing="YES">
            <BuildableReference
               BuildableIdentifier="primary"
               BlueprintIdentifier="__APP_TARGET__"
               BuildableName="LotusPlayer.app"
               BlueprintName="LotusPlayer"
               ReferencedContainer="container:LotusPlayer.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration="Debug"
      selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv="YES">
      <Testables>
         <TestableReference
            skipped="NO">
            <BuildableReference
               BuildableIdentifier="primary"
               BlueprintIdentifier="__TEST_TARGET__"
               BuildableName="LotusPlayerTests.xctest"
               BlueprintName="LotusPlayerTests"
               ReferencedContainer="container:LotusPlayer.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration="Debug"
      selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle="0"
      useCustomWorkingDirectory="NO"
      ignoresPersistentStateOnLaunch="NO"
      debugDocumentVersioning="YES"
      debugServiceExtension="internal"
      allowLocationSimulation="YES">
      <BuildableProductRunnable
         runnableDebuggingMode="0">
         <BuildableReference
            BuildableIdentifier="primary"
            BlueprintIdentifier="__APP_TARGET__"
            BuildableName="LotusPlayer.app"
            BlueprintName="LotusPlayer"
            ReferencedContainer="container:LotusPlayer.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration="Release"
      shouldUseLaunchSchemeArgsEnv="YES"
      savedToolIdentifier=""
      useCustomWorkingDirectory="NO"
      debugDocumentVersioning="YES">
      <BuildableProductRunnable
         runnableDebuggingMode="0">
         <BuildableReference
            BuildableIdentifier="primary"
            BlueprintIdentifier="__APP_TARGET__"
            BuildableName="LotusPlayer.app"
            BlueprintName="LotusPlayer"
            ReferencedContainer="container:LotusPlayer.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration="Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration="Release"
      revealArchiveInOrganizer="YES">
   </ArchiveAction>
</Scheme>
"""

WORKSPACE = """<?xml version="1.0" encoding="UTF-8"?>
<Workspace
   version = "1.0">
   <FileRef
      location = "self:">
   </FileRef>
</Workspace>
"""


def parse_openstep(text: str) -> dict:
    """极简 OpenStep plist 解析器，用于真正校验 pbxproj 语法（而非仅括号计数）。"""
    s = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    s = re.sub(r"^\s*//.*$", "", s, flags=re.M)
    tokens = re.findall(
        r'"(?:\\.|[^"\\])*"|[A-Za-z0-9_.$/+*<>~%@!?\\\'-]+|[=(){},;]', s)
    pos = 0

    def peek():
        return tokens[pos] if pos < len(tokens) else None

    def take():
        nonlocal pos
        v = tokens[pos]
        pos += 1
        return v

    def value():
        v = take()
        if v == "{":
            d = {}
            while peek() != "}":
                key = take()
                assert take() == "=", f"对象键 {key} 后缺少 ="
                d[key.strip('"')] = value()
                assert take() == ";", f"对象键 {key} 后缺少 ;"
            take()
            return d
        if v == "(":
            a = []
            while peek() != ")":
                a.append(value())
                if peek() == ",":
                    take()
            take()
            return a
        return v.strip('"')

    root = value()
    assert pos == len(tokens), f"存在无法解析的 token: {tokens[pos:pos + 5]}"
    return root


def validate(text: str, meta: dict) -> list[str]:
    issues: list[str] = []
    try:
        root = parse_openstep(text)
    except (AssertionError, IndexError) as exc:
        return [f"pbxproj 语法错误: {exc}"]

    objs = root.get("objects", {})
    if root.get("rootObject") not in objs:
        issues.append("rootObject 指向不存在的对象")
    if objs.get(root.get("rootObject", ""), {}).get("isa") != "PBXProject":
        issues.append("rootObject 不是 PBXProject")

    declared = set(objs)
    referenced = set(re.findall(r"\b[0-9A-F]{24}\b", text))
    missing = referenced - declared
    if missing:
        issues.append(f"引用了未声明的对象: {sorted(missing)}")

    isa_count: dict[str, int] = {}
    for ident, obj in objs.items():
        if not isinstance(obj, dict) or "isa" not in obj:
            issues.append(f"对象 {ident} 缺少 isa")
            continue
        isa_count[obj["isa"]] = isa_count.get(obj["isa"], 0) + 1
    for required in ("PBXNativeTarget", "PBXSourcesBuildPhase", "PBXResourcesBuildPhase",
                     "XCBuildConfiguration", "XCConfigurationList", "PBXFileReference"):
        if required not in isa_count:
            issues.append(f"缺少 {required} section")
    if isa_count.get("PBXNativeTarget", 0) != 2:
        issues.append("应有 2 个 target（App + Tests）")

    for ident, obj in objs.items():
        if obj.get("isa") == "XCBuildConfiguration":
            settings = obj.get("buildSettings", {})
            if "DEVELOPMENT_TEAM" in settings:
                issues.append(f"{ident} 硬编码了 DEVELOPMENT_TEAM，签名应留给使用者")
    return issues


def main() -> int:
    text, meta = build_project()
    check_only = "--check" in sys.argv
    if check_only:
        pbx = PROJ_DIR / "project.pbxproj"
        if not pbx.exists():
            print("❌ 尚无工程文件，请先不带 --check 运行")
            return 1
        text = pbx.read_text(encoding="utf-8")
    else:
        PROJ_DIR.mkdir(parents=True, exist_ok=True)
        (PROJ_DIR / "project.xcworkspace").mkdir(exist_ok=True)
        (PROJ_DIR / "xcshareddata" / "xcschemes").mkdir(parents=True, exist_ok=True)
        (PROJ_DIR / "project.pbxproj").write_text(text, encoding="utf-8")
        (PROJ_DIR / "project.xcworkspace" / "contents.xcworkspacedata").write_text(
            WORKSPACE, encoding="utf-8")
        (PROJ_DIR / "xcshareddata" / "xcschemes" / "LotusPlayer.xcscheme").write_text(
            SCHEME.replace("__APP_TARGET__", meta["app_target"])
                  .replace("__TEST_TARGET__", meta["test_target"]), encoding="utf-8")

    issues = validate(text, meta)
    print(f"{'校验' if check_only else '生成'}: ios/LotusPlayer.xcodeproj/project.pbxproj")
    print(f"  对象 {meta['objects']} 个 | Swift 文件 {meta['swift_files']} 个 | 资源 {meta['resources']} 项")
    if issues:
        for i in issues:
            print("  ❌", i)
        return 1
    print("  ✅ UUID 唯一、引用完整、括号平衡")
    if not check_only:
        print("  ✅ workspace 与 shared scheme 已写入")
        print("  下一步: 用 Xcode 打开 ios/LotusPlayer.xcodeproj，在 Signing & Capabilities 选自己的 Team")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
