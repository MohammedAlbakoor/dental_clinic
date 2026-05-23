class Failure {
  const Failure({required this.message, this.code, this.details});

  final String message;
  final String? code;
  final Object? details;
}
