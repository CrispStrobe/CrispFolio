import os,json,re
from benchmark_reader import sync_playwright,measure_page

url='https://crispstrobe.github.io/CrispFolio/'
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path=os.environ["PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH"],args=["--enable-unsafe-swiftshader"])
    commit=None
    for i in range(3):
        for mobile in [False,True]:
            for early in ([False,True] if (i+int(mobile))%2==0 else [True,False]):
                context=browser.new_context(locale='en-US',service_workers='block',viewport={"width":390,"height":844} if mobile else {"width":1365,"height":1050},is_mobile=mobile,has_touch=mobile)
                page=context.new_page()
                def change(route):
                    r=route.fetch()
                    html=r.text()
                    assert 'modulepreload' not in html and 'href="flutter_bootstrap.js"' in html
                    if early:
                        html=html.replace('<link rel="preload" href="flutter_bootstrap.js" as="script">','''<link rel="preload" href="flutter_bootstrap.js" as="script">
  <link rel="modulepreload" href="main.dart.mjs" crossorigin>''')
                    route.fulfill(response=r,body=html)
                page.route(re.compile('^https://crispstrobe[.]github[.]io/CrispFolio/(#.*)?$'),change)
                result=measure_page(page,url,mobile,commit,True)
                commit=result['commit']
                print(json.dumps({"early":early,"round":i,**result}),flush=True)
                context.close()
    browser.close()
