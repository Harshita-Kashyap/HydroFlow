String getGreeting() {
  final hour = DateTime.now().hour;

  if (hour < 12) return "Good Morning ☀️";
  if (hour < 17) return "Good Afternoon 🌤️";
  return "Good Evening 🌙";
}

String getMotivationMessage(int streak) {
  if (streak == 0) return "Start your hydration journey 💧";
  if (streak < 3) return "Good start! Keep going 💪";
  if (streak < 7) return "Amazing consistency 🔥";
  if (streak < 14) return "You are building a habit 🧠";
  return "Hydration master level unlocked 👑";
}