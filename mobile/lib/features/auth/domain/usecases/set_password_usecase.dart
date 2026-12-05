import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/use_case.dart';
import '../repositories/auth_repository.dart';

class SetPasswordParams extends Equatable {
  final String newPassword;

  const SetPasswordParams({required this.newPassword});

  @override
  List<Object?> get props => [newPassword];
}

/// Membuat password untuk akun yang belum punya, misalnya akun Google.
class SetPasswordUseCase implements UseCase<void, SetPasswordParams> {
  final AuthRepository repository;

  SetPasswordUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(SetPasswordParams params) {
    return repository.setPassword(newPassword: params.newPassword);
  }
}
