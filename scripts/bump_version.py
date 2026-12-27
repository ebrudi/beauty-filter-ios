import os
import re
import subprocess
import time
from pathlib import Path


def main() -> None:
    build_num = os.environ.get("PROJECT_BUILD_NUMBER") or str(int(time.time()) // 60)
    print(f"Using build number: {build_num}")

    project_yml = Path("project.yml")
    if project_yml.exists():
        text = project_yml.read_text(encoding="utf-8")
        if "CURRENT_PROJECT_VERSION:" in text:
            text = re.sub(
                r'CURRENT_PROJECT_VERSION:\s*"?[^"\n]+"?',
                f'CURRENT_PROJECT_VERSION: "{build_num}"',
                text,
            )
        else:
            text = text.replace(
                '        SWIFT_VERSION: "5.0"',
                f'        SWIFT_VERSION: "5.0"\n        CURRENT_PROJECT_VERSION: "{build_num}"',
            )
        project_yml.write_text(text, encoding="utf-8")

    info_plist = Path("Config/Info.plist")
    if info_plist.exists():
        res = subprocess.run(
            ["/usr/libexec/PlistBuddy", "-c", f"Set :CFBundleVersion {build_num}", str(info_plist)],
            capture_output=True,
            text=True,
        )
        if res.returncode != 0:
            subprocess.run(
                ["/usr/libexec/PlistBuddy", "-c", f"Add :CFBundleVersion string {build_num}", str(info_plist)],
                check=False,
            )


if __name__ == "__main__":
    main()
