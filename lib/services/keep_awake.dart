export 'keep_awake_stub.dart'
    if (dart.library.html) 'keep_awake_web.dart'
    if (dart.library.io) 'keep_awake_io.dart';
