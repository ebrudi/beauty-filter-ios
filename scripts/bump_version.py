import re
import subprocess
import time
from pathlib import Path


def run_plist_buddy(*arguments: str, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["/usr/libexec/PlistBuddy", *arguments],
        capture_output=True,
        text=True,
        check=check,
    )


def main() -> None:
    # PROJECT_BUILD_NUMBER may be reset or remain at "1" in CodeMagic.
    # Use a monotonically increasing Unix timestamp so every upload gets a
    # build number greater than previously uploaded builds.
    build_num = str(int(time.time()))
    if not build_num.isdigit() or int(build_num) <= 1:
        raise RuntimeError(f"Invalid App Store build number: {build_num}")

    print(f"Using App Store build number (CFBundleVersion): {build_num}")

    project_yml = Path("project.yml")
    if project_yml.exists():
        text = project_yml.read_text(encoding="utf-8")
        current_version = f'        CURRENT_PROJECT_VERSION: "{build_num}"'
        if re.search(r"^\s*CURRENT_PROJECT_VERSION:", text, flags=re.MULTILINE):
            text = re.sub(
                r"^\s*CURRENT_PROJECT_VERSION:.*$",
                current_version,
                text,
                flags=re.MULTILINE,
            )
        else:
            swift_line = '        SWIFT_VERSION: "5.0"'
            if swift_line not in text:
                raise RuntimeError("Could not find SWIFT_VERSION in project.yml")
            text = text.replace(
                swift_line,
                swift_line
                + f'\n{current_version}'
                + '\n        VERSIONING_SYSTEM: "apple-generic"',
                1,
            )
        if 'VERSIONING_SYSTEM: "apple-generic"' not in text:
            text = text.replace(
                current_version,
                current_version + '\n        VERSIONING_SYSTEM: "apple-generic"',
                1,
            )
        project_yml.write_text(text, encoding="utf-8")

    info_plist = Path("Config/Info.plist")
    if not info_plist.exists():
        raise FileNotFoundError("Config/Info.plist was not found")

    set_result = run_plist_buddy(
        "-c", f"Set :CFBundleVersion {build_num}", str(info_plist), check=False
    )
    if set_result.returncode != 0:
        run_plist_buddy(
            "-c", f"Add :CFBundleVersion string {build_num}", str(info_plist)
        )

    actual_version = run_plist_buddy(
        "-c", "Print :CFBundleVersion", str(info_plist)
    ).stdout.strip()
    if actual_version != build_num:
        raise RuntimeError(
            f"CFBundleVersion verification failed: expected {build_num}, got {actual_version}"
        )

    print(f"Verified Config/Info.plist CFBundleVersion: {actual_version}")


if __name__ == "__main__":
    main()
