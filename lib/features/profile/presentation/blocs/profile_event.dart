import 'package:equatable/equatable.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class LoadProfileEvent extends ProfileEvent {
  const LoadProfileEvent();
}

/// Forgets the signed-in customer after logout.
class ResetProfileEvent extends ProfileEvent {
  const ResetProfileEvent();
}

class SubmitUpdateProfileEvent extends ProfileEvent {
  final String name;
  final String? email;

  const SubmitUpdateProfileEvent({required this.name, this.email});

  @override
  List<Object?> get props => [name, email];
}

class SubmitChangePasswordEvent extends ProfileEvent {
  final String newPassword;

  const SubmitChangePasswordEvent({
    required this.newPassword,
  });

  @override
  List<Object?> get props => [newPassword];
}
