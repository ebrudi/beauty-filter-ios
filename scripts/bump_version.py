import re
import time
from pathlib import Path


def main() -> None:
    # Do not use PROJECT_BUILD_NUMBER: some CodeMagic configurations reset it
    # to 1 for every workflow run, which App Store Connect rejects.
    build_num = str(int(time.time()))
    if not build_num.isdigit() or int(build_num) <= 1:
        raise RuntimeError(f"Invalid App Store build number: {build_num}")

    project_yml = Path("project.yml")
    if not project_yml.is_file():
        raise FileNotFoundError("project.yml was not found")

    content = project_yml.read_text(encoding="utf-8")
    settings = (
        f'        CURRENT_PROJECT_VERSION: "{build_num}"\n'
        '        VERSIONING_SYSTEM: "apple-generic"'
    )

    if re.search(r"^\s*CURRENT_PROJECT_VERSION:", content, flags=re.MULTILINE):
        content = re.sub(
            r"^\s*CURRENT_PROJECT_VERSION:.*$",
            f'        CURRENT_PROJECT_VERSION: "{build_num}"',
            content,
            flags=re.MULTILINE,
        )
        if re.search(r"^\s*VERSIONING_SYSTEM:", content, flags=re.MULTILINE):
            content = re.sub(
                r"^\s*VERSIONING_SYSTEM:.*$",
                '        VERSIONING_SYSTEM: "apple-generic"',
                content,
                flags=re.MULTILINE,
            )
        else:
            content = re.sub(
                r'^(\s*CURRENT_PROJECT_VERSION:.*)$',
                r'\1\n        VERSIONING_SYSTEM: "apple-generic"',
                content,
                count=1,
                flags=re.MULTILINE,
            )
    else:
        swift_line = '        SWIFT_VERSION: "5.0"'
        if swift_line not in content:
            raise RuntimeError("Could not find SWIFT_VERSION in project.yml")
        content = content.replace(swift_line, swift_line + "\n" + settings, 1)

    project_yml.write_text(content, encoding="utf-8")
    print(f"Using App Store build number (CURRENT_PROJECT_VERSION): {build_num}")
    print("Build number written to project.yml; XcodeGen will apply it to the target.")
    print("Config/Info.plist is intentionally left untouched.")


if __name__ == "__main__":
    main()
