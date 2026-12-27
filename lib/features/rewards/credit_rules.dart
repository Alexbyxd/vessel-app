/// Reglas de economía de créditos (S8).
int creditsForFocus(int plannedSeconds) => (plannedSeconds ~/ 600).clamp(1, 6);

const int creditsForDiary = 2;
const int creditsForActivity = 1;
const int creditsForTransaction = 1;
const int creditsForGoal = 25;
const int creditsForStreak = 5;

const int maxActivitiesPerDay = 8;
const int streakDays = 7;
