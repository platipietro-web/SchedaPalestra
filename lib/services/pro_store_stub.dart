import '../data/storage.dart';
import 'pro.dart';

/// Web: gli acquisti Apple non sono disponibili. Pro si acquista dall'app
/// per iPhone.
ProStore createProStore(KeyValueStore store) => _WebProStore(store);

class _WebProStore extends FakeProStore {
  _WebProStore(super.store) : super(purchasable: false);

  @override
  bool get platformUnsupported => true;
}
