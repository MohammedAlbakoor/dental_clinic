import 'package:intl/intl.dart';

class Formatters {
  const Formatters._();

  static final DateFormat shortDate = DateFormat.yMd();
  static final DateFormat shortDateTime = DateFormat.yMd().add_jm();
}
