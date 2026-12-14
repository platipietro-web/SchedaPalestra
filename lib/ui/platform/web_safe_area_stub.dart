import 'package:flutter/widgets.dart';

// Fuori dal web (iOS nativo, test) i margini di sistema arrivano già da
// Flutter: queste funzioni non fanno nulla.

void enableWebEdgeToEdge() {}

EdgeInsets readWebSafeAreaInsets() => EdgeInsets.zero;

VoidCallback listenWebSafeAreaChanges(VoidCallback onChange) => () {};
