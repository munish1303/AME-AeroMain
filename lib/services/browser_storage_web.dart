import 'dart:html' as html;

class BrowserStorage {
  String? read(String key) => html.window.localStorage[key];

  void write(String key, String value) {
    html.window.localStorage[key] = value;
  }
}

BrowserStorage createBrowserStorage() => BrowserStorage();
