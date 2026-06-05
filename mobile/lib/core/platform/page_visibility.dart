import 'visibility_stub.dart'
    if (dart.library.html) 'visibility_web.dart';

void listenPageVisible(void Function() onVisible) => registerVisibilityListener(onVisible);
