import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_agro/src/data/app_update.dart';

const good = {
  'build': 3,
  'name': '0.3.0',
  'url': 'https://smart-agro-10ae4.web.app/app/Smart-Agro.apk',
  'notes_ta': 'புதிய வசதிகள்',
};

void main() {
  test('only https APK links on our own site are accepted', () {
    expect(AppUpdate.parse(good)!.build, 3);
    expect(AppUpdate.parse({...good, 'url': 'http://smart-agro-10ae4.web.app/app/Smart-Agro.apk'}), isNull);
    expect(AppUpdate.parse({...good, 'url': 'https://evil.example.com/Smart-Agro.apk'}), isNull);
    expect(AppUpdate.parse({...good, 'url': 'https://smart-agro-10ae4.web.app/app/page.html'}), isNull);
    expect(AppUpdate.parse({...good, 'build': '3'}), isNull);
    expect(AppUpdate.parse(null), isNull);
  });

  test('newer build -> offer; same or older -> nothing; errors -> nothing', () async {
    http.Client client(Object body, [int code = 200]) =>
        MockClient((_) async => http.Response(body is String ? body : '{"build":3,"name":"0.3.0","url":"https://smart-agro-10ae4.web.app/app/Smart-Agro.apk"}', code));
    expect((await AppUpdate.check(client: client(good), currentBuild: 2))!.name, '0.3.0');
    expect(await AppUpdate.check(client: client(good), currentBuild: 3), isNull);
    expect(await AppUpdate.check(client: client(good), currentBuild: 9), isNull);
    expect(await AppUpdate.check(client: client('not json'), currentBuild: 1), isNull);
    expect(await AppUpdate.check(client: client(good, 404), currentBuild: 1), isNull);
  });
}
