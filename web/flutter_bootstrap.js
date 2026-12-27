{{flutter_js}}
{{flutter_build_config}}

// No serviceWorkerSettings: Flutter's service worker is deprecated and only
// unregisters itself, so registering it on every visit is wasted work.
_flutter.loader.load();
