class AppDateUtils {
  const AppDateUtils._();

  static DateTime startOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }
}
