import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:the_time_i_got_reincarnated_as_my_parents/data/database_helper.dart';

void main() {
  test(
    'both adulthood scenes are reachable and no life stage is lost',
    () async {
      sqfliteFfiInit();
      final database = DatabaseHelper.forTest(factory: databaseFactoryFfi);
      addTearDown(database.close);

      const call = 'The 11:00 PM Burnout Call';
      const apology = 'The Unspoken Apology';
      for (var age = 10; age <= 30; age++) {
        final run = await database.getScenariosForTargetAge(age);
        final titles = [for (final scenario in run) scenario.title];

        expect(run.length, lessThanOrEqualTo(8), reason: 'age $age');
        expect(titles.contains(call), age >= 24, reason: 'age $age');
        expect(titles.contains(apology), age >= 27, reason: 'age $age');
        expect(
          [for (final scenario in run) scenario.minAge],
          orderedEquals([for (final scenario in run) scenario.minAge]..sort()),
          reason: 'age $age',
        );
        if (age >= 24) {
          expect(
            {for (final scenario in run) scenario.ageStage},
            {
              'Infancy',
              'Early Childhood',
              'Childhood',
              'Pre-Teen',
              'Teenager',
              'Young Adult',
              'Adulthood',
            },
            reason: 'age $age',
          );
        }
      }
    },
  );
}
