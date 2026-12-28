{{flutter_js}}
{{flutter_build_config}}

// Register the offline-first PWA service worker scoped to the deployment path
// (including GitHub Pages subpaths like /CrispFolio/).
if ("serviceWorker" in navigator) {
  const register = () => navigator.serviceWorker.register("./sw.js", {
    scope: "./", updateViaCache: "none"
  }).catch(() => {});
  if (document.readyState === "complete") register();
  else window.addEventListener("load", register, { once: true });
}

// Everything the app needs comes with it. Without this line Flutter would load
// missing characters from Google and so tell Google what is being read.
_flutter.loader.load({ config: { fontFallbackBaseUrl: "fallback-fonts/" } });
