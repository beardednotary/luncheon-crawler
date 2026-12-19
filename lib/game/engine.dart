import 'dart:math';

import 'state.dart';
import 'story.dart';

class GameEngine {
  GameEngine(this.story, {int Function()? rollD20})
    : rollD20 = rollD20 ?? (() => Random().nextInt(20) + 1);
  final Story story;
  final int Function() rollD20;

  ({int amount, List<String> reasons}) modifiers(
    GameState state,
    Choice choice,
  ) {
    var amount = state.depleted ? -2 : 0;
    final reasons = <String>[if (state.depleted) 'Professionally Depleted: −2'];
    for (final modifier in choice.modifiers) {
      if (modifier.when.matches(state)) {
        amount += modifier.amount;
        reasons.add(
          '${modifier.reason}: ${modifier.amount >= 0 ? '+' : ''}${modifier.amount}',
        );
      }
    }
    return (amount: amount, reasons: reasons);
  }

  GameState resolve(GameState state, String choiceId, {int? forcedRoll}) {
    if (state.awaitingContinue || state.complete || state.dayComplete) {
      throw StateError('The current encounter is already resolved.');
    }
    final encounter = story.encounters[state.encounterId]!;
    final choice = encounter.choices.firstWhere(
      (c) => c.id == choiceId,
      orElse: () => throw ArgumentError('Unknown choice: $choiceId'),
    );
    if (!choice.available(state)) {
      throw ArgumentError('Choice is not available: $choiceId');
    }
    final mods = modifiers(state, choice);
    final roll = choice.resolution == Resolution.dice
        ? (forcedRoll ?? rollD20())
        : null;
    if (roll != null && (roll < 1 || roll > 20)) {
      throw ArgumentError('A D20 result must be between 1 and 20.');
    }
    // A decision with no skill attached records 0, and never rolls.
    final attribute = switch (choice.attribute) {
      final skill? => state.attributes[skill]!,
      null => 0,
    };
    final succeeded =
        choice.resolution == Resolution.automatic ||
        (roll ?? 0) + attribute + mods.amount >= choice.threshold;
    final outcome = succeeded ? choice.success : choice.failure!;
    final effects = outcome.effects;
    final energy = (state.energy + effects.energy).clamp(0, 10);
    final reputation = (state.reputation + effects.reputation).clamp(0, 100);
    final trust = {...state.trust};
    for (final entry in effects.trust.entries) {
      trust[entry.key] = (trust[entry.key]! + entry.value).clamp(-5, 5);
    }
    final decision = Decision(
      encounterId: encounter.id,
      choiceId: choice.id,
      succeeded: succeeded,
      roll: roll,
      attributeValue: attribute,
      modifier: choice.resolution == Resolution.automatic ? 0 : mods.amount,
      reasons: choice.resolution == Resolution.automatic ? [] : mods.reasons,
      energyChange: energy - state.energy,
      reputationChange: reputation - state.reputation,
      trustChanges: {
        for (final key in effects.trust.keys)
          key: trust[key]! - state.trust[key]!,
      },
    );
    return state.copyWith(
      energy: energy,
      reputation: reputation,
      trust: trust,
      flags: {...state.flags, ...effects.flags},
      history: [...state.history, decision],
      awaitingContinue: true,
    );
  }

  GameState advance(GameState state) {
    if (!state.awaitingContinue) {
      throw StateError('Resolve an encounter first.');
    }
    final next = state.pending!.outcome(story).next;
    final newDay =
        next != 'report' &&
        story.encounters[next]!.day > story.encounters[state.encounterId]!.day;
    return state.copyWith(
      encounterId: next,
      awaitingContinue: false,
      dayComplete: newDay,
    );
  }

  /// Leaves the day report. Energy restores overnight; nothing else does.
  GameState beginDay(GameState state) {
    if (!state.dayComplete) throw StateError('No day has ended.');
    return state.copyWith(dayComplete: false, energy: 10);
  }
}
