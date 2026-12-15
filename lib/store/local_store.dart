/// Where the app keeps the one thing that is the browser's business.
///
/// The account, its rounds and its saved beats all live in the shared
/// database, so a reload only has to remember who was signed in: the token
/// written here says that, and nothing else.
library;

export 'local_store_stub.dart'
    if (dart.library.js_interop) 'local_store_web.dart';
