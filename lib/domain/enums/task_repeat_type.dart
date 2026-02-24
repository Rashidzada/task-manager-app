enum TaskRepeatType { none, daily, weekly, monthly }

extension TaskRepeatTypeX on TaskRepeatType {
  String get label => switch (this) {
        TaskRepeatType.none => 'None',
        TaskRepeatType.daily => 'Daily',
        TaskRepeatType.weekly => 'Weekly',
        TaskRepeatType.monthly => 'Monthly',
      };
}
