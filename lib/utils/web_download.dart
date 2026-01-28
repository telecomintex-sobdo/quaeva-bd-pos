export 'web_download_stub.dart'
    if (dart.library.html) 'web_download_html.dart'
    if (dart.library.js_interop) 'web_download_web.dart';
