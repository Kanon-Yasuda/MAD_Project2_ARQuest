// ignore_for_file: avoid_print
import '../ai/generated_quest.dart';
import '../ai/location_metadata.dart';
import '../ai/quest_generator.dart';
import '../ai/quest_validator.dart';
import '../ai/random_baseline_generator.dart';
import '../ai/sample_locations.dart';

void main() {
  final generator = QuestGenerator();
  final baseline = RandomBaselineGenerator();
  final validator = QuestValidator();

  const trials = 100;

  int totalTests = 0;
  int passedTests = 0;

  void check(String name, bool condition) {
    totalTests++;

    if (condition) {
      passedTests++;
      print('PASS: $name');
    } else {
      print('FAIL: $name');
    }
  }

  GeneratedQuest generate(
    String difficulty,
    int seed, {
    bool random = false,
    String gameMode = 'map',
    List<LocationMetadata> locations = SampleLocations.locations,
  }) {
    if (random) {
      return baseline.generateQuest(
        locations: locations,
        difficulty: difficulty,
        gameMode: gameMode,
        centerLatitude: SampleLocations.centerLatitude,
        centerLongitude: SampleLocations.centerLongitude,
        radiusMeters: SampleLocations.radiusMeters,
        seed: seed,
      );
    }

    return generator.generateQuest(
      locations: locations,
      difficulty: difficulty,
      gameMode: gameMode,
      centerLatitude: SampleLocations.centerLatitude,
      centerLongitude: SampleLocations.centerLongitude,
      radiusMeters: SampleLocations.radiusMeters,
      seed: seed,
    );
  }

  bool rejects(void Function() action) {
    try {
      action();
      return false;
    } catch (_) {
      return true;
    }
  }

  print('====================================');
  print('ARQuest AI Evaluation');
  print('====================================');

  final easy = generate('easy', 42);
  final medium = generate('medium', 42);
  final hard = generate('hard', 42);

  check('T1 - Easy has 3 clues', easy.clueCount == 3);
  check('T2 - Medium has 5 clues', medium.clueCount == 5);
  check('T3 - Hard has 7 clues', hard.clueCount == 7);

  check('T4 - Easy total points', easy.totalPoints == 150);
  check('T5 - Medium total points', medium.totalPoints == 375);
  check('T6 - Hard total points', hard.totalPoints == 700);

  check(
    'T7 - Quest passes validation',
    validator.isValid(quest: easy, locations: SampleLocations.locations),
  );

  check(
    'T8 - Excluded locations are not selected',
    hard.locationIds.every((id) => id.startsWith('L')),
  );

  check(
    'T9 - No duplicate locations',
    hard.locationIds.toSet().length == hard.clueCount,
  );

  final repeated = generate('easy', 42);

  check(
    'T10 - Same seed produces same result',
    easy.signature == repeated.signature &&
        easy.clues.map((c) => c.hint).join('|') ==
            repeated.clues.map((c) => c.hint).join('|'),
  );

  check(
    'T11 - Camera mode supported by generator',
    generate('easy', 42, gameMode: 'camera').gameMode == 'camera',
  );

  check(
    'T12 - Invalid difficulty rejected',
    rejects(() => generate('invalid', 42)),
  );

  check(
    'T13 - Invalid game mode rejected',
    rejects(() => generate('easy', 42, gameMode: 'invalid')),
  );

  check(
    'T14 - Insufficient locations rejected',
    rejects(
      () => generate(
        'hard',
        42,
        locations: SampleLocations.locations.take(2).toList(),
      ),
    ),
  );

  check(
    'T15 - Empty locations rejected',
    rejects(() => generate('easy', 42, locations: [])),
  );

  print('');
  print('====================================');
  print('Rule-Based AI vs Random Baseline');
  print('====================================');

  for (final difficulty in ['easy', 'medium', 'hard']) {
    int aiValid = 0;
    int baselineValid = 0;

    int aiSafe = 0;
    int baselineSafe = 0;

    double aiDistance = 0;
    double baselineDistance = 0;

    final aiSignatures = <String>{};
    final baselineSignatures = <String>{};

    for (int seed = 0; seed < trials; seed++) {
      for (final useBaseline in [false, true]) {
        try {
          final quest = generate(difficulty, seed, random: useBaseline);

          final safe = quest.locationIds.every((id) => id.startsWith('L'));

          if (safe) {
            if (useBaseline) {
              baselineSafe++;
            } else {
              aiSafe++;
            }
          }

          final valid = validator.isValid(
            quest: quest,
            locations: SampleLocations.locations,
          );

          if (!valid) {
            continue;
          }

          final distance = validator.calculateRouteDistance(quest);

          if (useBaseline) {
            baselineValid++;
            baselineDistance += distance;
            baselineSignatures.add(quest.signature);
          } else {
            aiValid++;
            aiDistance += distance;
            aiSignatures.add(quest.signature);
          }
        } catch (error) {
          print(
            'Generation failed: $difficulty, '
            'seed=$seed, baseline=$useBaseline, $error',
          );
        }
      }
    }

    final aiAverage = aiValid == 0 ? 0.0 : aiDistance / aiValid;

    final baselineAverage = baselineValid == 0
        ? 0.0
        : baselineDistance / baselineValid;

    final improvement = baselineAverage == 0 || aiValid == 0
        ? 0.0
        : (baselineAverage - aiAverage) / baselineAverage * 100;

    print('');
    print('Difficulty: ${difficulty.toUpperCase()}');
    print('Trials per method: $trials');

    print('AI Safety Rate: ${aiSafe / trials * 100}%');
    print(
      'Baseline Safety Rate: '
      '${baselineSafe / trials * 100}%',
    );

    print('AI Solvability Rate: ${aiValid / trials * 100}%');
    print(
      'Baseline Solvability Rate: '
      '${baselineValid / trials * 100}%',
    );

    print(
      'AI Novelty Rate: '
      '${aiValid == 0 ? 0 : aiSignatures.length / aiValid * 100}%',
    );
    print(
      'Baseline Novelty Rate: '
      '${baselineValid == 0 ? 0 : baselineSignatures.length / baselineValid * 100}%',
    );

    print(
      'AI Average Distance: '
      '${aiAverage.toStringAsFixed(2)} meters',
    );
    print(
      'Baseline Average Distance: '
      '${baselineAverage.toStringAsFixed(2)} meters',
    );

    print(
      'Distance Improvement: '
      '${improvement.toStringAsFixed(2)}%',
    );

    check('$difficulty - AI validation rate', aiValid == trials);

    check('$difficulty - Baseline validation rate', baselineValid == trials);

    check(
      '$difficulty - Both methods exclude unsafe fixtures',
      aiSafe == trials && baselineSafe == trials,
    );
  }

  print('');
  print('====================================');
  print('Total generation attempts: ${trials * 3 * 2}');
  print('RESULT: $passedTests / $totalTests tests passed');
  print('====================================');

  if (passedTests != totalTests) {
    throw StateError('AI evaluation tests failed.');
  }
}
