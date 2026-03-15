import 'package:equatable/equatable.dart';
import '../../../auth/data/models/login_request_model.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object> get props => [];
}

class LoginRequested extends AuthEvent {
  final LoginRequestModel request;

  const LoginRequested(this.request);

  @override
  List<Object> get props => [request];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

class CheckAuthStatus extends AuthEvent {
  const CheckAuthStatus();
}

class GetCurrentUser extends AuthEvent {
  const GetCurrentUser();
}

class AvatarUpdated extends AuthEvent {
  final String? avatarUrl;

  const AvatarUpdated(this.avatarUrl);

  @override
  List<Object> get props => [avatarUrl ?? ''];
}
