import re
import time
from pathlib import Path


def set_yaml_setting(content: str, key: str, value: str) -> str:
    pattern = rf"^        {re.escape(key)}:.*$"
    replacement = f'        {key}: "{value}"'
    if re.search(pattern, content, flags=re.MULTILINE):
        return re.sub(pattern, replacement, content, flags=re.MULTILINE)
    anchor = '        SWIFT_VERSION: "5.0"'
    if anchor not in content:
        raise RuntimeError("Could not find target base settings in project.yml")
    return content.replace(anchor, anchor + "\n" + replacement, 1)


def main() -> None:
    # Ignore PROJECT_BUILD_NUMBER because CodeMagic may reset it to 1.
    build_num = str(int(time.time()))
    if not build_num.isdigit() or int(build_num) <= 1:
        raise RuntimeError(f"Invalid App Store build number: {build_num}")

    project_yml = Path("project.yml")
    if not project_yml.is_file():
        raise FileNotFoundError("project.yml was not found")

    content = project_yml.read_text(encoding="utf-8")
    content = set_yaml_setting(content, "CURRENT_PROJECT_VERSION", build_num)
    content = set_yaml_setting(content, "VERSIONING_SYSTEM", "apple-generic")
    content = set_yaml_setting(
        content, "INFOPLIST_KEY_CFBundleVersion", "$(CURRENT_PROJECT_VERSION)"
    )

    # XcodeGen's info.properties writes this key into the generated app plist.
    info_anchor = '        CFBundleDisplayName: BeautyFilter'
    info_property = '        CFBundleVersion: "$(CURRENT_PROJECT_VERSION)"'
    if info_anchor not in content:
        raise RuntimeError("Could not find CFBundleDisplayName in project.yml")
    content = re.sub(
        r"^\s*CFBundleVersion:.*\n",
        "",
        content,
        flags=re.MULTILINE,
    )
    content = content.replace(info_anchor, info_anchor + "\n" + info_property, 1)

    project_yml.write_text(content, encoding="utf-8")
    Path(".codemagic_build_number").write_text(build_num + "\n", encoding="utf-8")

    print(f"Expected App Store CFBundleVersion: {build_num}")
    print("Configured Xcode build settings and XcodeGen Info.plist property.")


if __name__ == "__main__":
    main()
