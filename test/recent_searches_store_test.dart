import 'package:flutter_test/flutter_test.dart';
import 'package:lafzi/data/recent_searches_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('recent searches deduplicates case-insensitively and caps length', () async {
    final store = RecentSearchesStore();

    for (final q in const [
      'bismillah',
      'alhamdulillah',
      'allahu samad',
      'yabunayya',
      'ulil albab',
      'koddamat ligod',
      'innallaha',
    ]) {
      await store.add(q);
    }

    var items = await store.load();
    expect(items.length, RecentSearchesStore.maxItems);
    expect(items.first, 'innallaha');
    expect(items, isNot(contains('bismillah')));

    await store.add('ALLAHU SAMAD');
    items = await store.load();
    expect(items.first, 'ALLAHU SAMAD');
    expect(items.where((e) => e.toLowerCase() == 'allahu samad').length, 1);

    await store.remove('yabunayya');
    expect(await store.load(), isNot(contains('yabunayya')));

    await store.clear();
    expect(await store.load(), isEmpty);
  });
}
