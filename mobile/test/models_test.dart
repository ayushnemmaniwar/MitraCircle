import 'package:flutter_test/flutter_test.dart';
import 'package:mitracircle/data/mock_data.dart';
import 'package:mitracircle/models.dart';

void main() {
  test('serializes multiple previous employers and keeps the legacy value', () {
    final profile = seedCurrentUser.copyWith(
      previousCompanies: ['TCS', 'Infosys'],
    );

    final json = profile.toDbJson();

    expect(json['previous_companies'], ['TCS', 'Infosys']);
    expect(json['previous_company'], 'TCS');
    expect(Profile.fromJson(json).previousCompanies, ['TCS', 'Infosys']);
  });

  test('loads the previous employer from legacy profile data', () {
    final legacyJson = seedCurrentUser.toDbJson()
      ..remove('previous_companies')
      ..['previous_company'] = 'TCS';

    expect(Profile.fromJson(legacyJson).previousCompanies, ['TCS']);
  });
}
