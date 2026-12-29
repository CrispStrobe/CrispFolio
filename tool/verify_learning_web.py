"""Check IndexedDB on an isolated localhost origin across three Chromium launches.

Run after Flutter pub get in app. Requires Playwright and a Chromium install.
No credentials, personal profile or managed test service are used.
"""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
from threading import Thread

from playwright.sync_api import sync_playwright


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--browser", help="Path to a local Chromium executable")
    parser.add_argument("--single-process", action="store_true", help="For constrained Linux containers")
    parser.add_argument("--compiled", type=Path, help="Precompiled check_learning_web.dart JS")
    args = parser.parse_args()
    app = Path(__file__).resolve().parents[1] / "app"
    with TemporaryDirectory(prefix="folio-learning-web-") as tmp:
        base = Path(tmp)
        public = base / "public"
        public.mkdir()
        (public / "index.html").write_text(
            '<!doctype html><meta charset="utf-8"><body>loading<script defer src="check.js"></script>',
            encoding="utf-8",
        )
        output = public / "check.js"
        if args.compiled:
            shutil.copyfile(args.compiled, output)
        else:
            subprocess.run(
                ["dart", "compile", "js", "-O1", "-o", str(output), "tool/check_learning_web.dart"],
                cwd=app, check=True,
            )
        server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=str(public)))
        origin = f"http://127.0.0.1:{server.server_port}"
        thread = Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            with sync_playwright() as pw:
                for phase in ("write", "restore", "verify"):
                    context = pw.chromium.launch_persistent_context(
                        user_data_dir=str(base / "isolated"), executable_path=args.browser,
                        headless=True, args=["--disable-background-networking", "--disable-gpu",
                            *(["--single-process", "--no-zygote"] if args.single_process else [])],
                    )
                    try:
                        page = context.pages[0] if context.pages else context.new_page()
                        errors = []
                        page.on("pageerror", lambda exc: errors.append(str(exc)))
                        page.goto(f"{origin}/?phase={phase}")
                        try:
                            page.get_by_text(f"passed-{phase}", exact=True).wait_for(timeout=15000)
                        except Exception as exc:
                            raise RuntimeError(f"Failed {phase}: {errors}") from exc
                        if errors:
                            raise RuntimeError(errors)
                        print(f"{phase} passed on {context.browser.version}", flush=True)
                    finally:
                        context.close()
        finally:
            server.shutdown()
            server.server_close()
            thread.join()


if __name__ == "__main__":
    main()
