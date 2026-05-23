import '../api/api_exception.dart';
import 'failure.dart';

class ErrorMapper {
  const ErrorMapper._();

  static Failure toFailure(Object error) {
    if (error is ApiException) {
      return Failure(
        message: error.message,
        code: error.statusCode?.toString(),
        details: error.errors,
      );
    }

    return Failure(message: error.toString());
  }
}
