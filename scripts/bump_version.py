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
    # PROJECT_BUILD_NUMBER may be reset to 1 in CodeMagic. Use a fresh,
    # monotonically increasing Unix timestamp for App Store CFBundleVersion.
    build_num = str(int(time.time()))
    if not build_num.isdigit() or int(build_num) <= 1:
        raise RuntimeError(f"Invalid App Store build number: {build_num}")

    project_yml = Path("project.yml")
    if not project_yml.is_file():
        raise FileNotFoundError("project.yml was not found")

    content = project_yml.read_text(encoding="utf-8")
    content = set_yaml_setting(content, "CURRENT_PROJECT_VERSION", build_num)
    content = set_yaml_setting(content, "VERSIONING_SYSTEM", "apple-generic")
    # Explicitly write CFBundleVersion into the generated Info.plist.
    content = set_yaml_setting(
        content, "INFOPLIST_KEY_CFBundleVersion", "$(CURRENT_PROJECT_VERSION)"
    )
    project_yml.write_text(content, encoding="utf-8")

    print(f"Using App Store build number (CFBundleVersion): {build_num}")
    print("Configured CURRENT_PROJECT_VERSION and INFOPLIST_KEY_CFBundleVersion.")
    print("XcodeGen will generate the app Info.plist with this build number.")


if __name__ == "__main__":
    main()
