{{flutter_js}}
{{flutter_build_config}}

// Register the offline-first PWA service worker scoped to the deployment path
// (including GitHub Pages subpaths like /CrispFolio/).
if ("serviceWorker" in navigator) {
  window.addEventListener("load", () => {
    navigator.serviceWorker.register("./sw.js", { scope: "./" }).catch(() => {});
  });
}

// Everything the app needs comes with it. Without this line Flutter would load
// missing characters from Google and so tell Google what is being read.
_flutter.loader.load({ config: { fontFallbackBaseUrl: "fallback-fonts/" } });
