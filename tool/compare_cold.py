"""Opt-in paired cold starts with and without the Wasm support module hint."""
import json
import os
import re

SITE = 'https://crispstrobe.github.io/CrispFolio/'
BOOTSTRAP = '<link rel="preload" href="flutter_bootstrap.js" as="script">'
MODULE = '<link rel="modulepreload" href="main.dart.mjs" crossorigin>'


def with_hint(html, early):
    """Use the same control and treatment whether the live hint is on or off."""
    if html.count(BOOTSTRAP) != 1 or html.count(MODULE) > 1:
        raise ValueError('Unexpected reader entry points')
    control = html.replace(MODULE, '')
    if 'rel="modulepreload"' in control:
        raise ValueError('Unrecognized module preload')
    return control.replace(BOOTSTRAP, BOOTSTRAP + '\n  ' + MODULE) if early else control


def main():
    from benchmark_reader import measure_page, sync_playwright

    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path=os.environ["PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH"],
            args=["--enable-unsafe-swiftshader"],
        )
        commit = None
        for i in range(3):
            for mobile in (False, True):
                for early in ((False, True) if (i + int(mobile)) % 2 == 0 else (True, False)):
                    context = browser.new_context(
                        locale='en-US', service_workers='block',
                        viewport=({"width": 390, "height": 844} if mobile
                                  else {"width": 1365, "height": 1050}),
                        is_mobile=mobile, has_touch=mobile,
                    )
                    page = context.new_page()

                    def change(route, early=early):
                        response = route.fetch()
                        route.fulfill(response=response, body=with_hint(response.text(), early))

                    page.route(re.compile('^' + re.escape(SITE) + r'(#.*)?$'), change)
                    result = measure_page(page, SITE, mobile, commit, True)
                    commit = result['commit']
                    print(json.dumps({"early": early, "round": i, **result}), flush=True)
                    context.close()
        browser.close()


if __name__ == '__main__':
    main()
