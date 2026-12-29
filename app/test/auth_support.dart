import 'dart:async';

import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/repositories/auth_repository.dart';

import 'sync_support.dart';

const testUser = AuthUser(id: testUserId, email: 'emi@example.com');

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.currentUser});

  @override
  AuthUser? currentUser;

  final controller = StreamController<AuthEvent>.broadcast();
  final calls = <String>[];
  AppException? failure;
  String? coupleId;
  Object? coupleFailure;
  bool secondCodeNeeded = false;

  void emit(AuthUser? user, {bool recovery = false}) {
    currentUser = user;
    controller.add(AuthEvent(user, recovery: recovery));
  }

  void _record(String call) {
    calls.add(call);
    if (failure case final error?) throw error;
  }

  @override
  Stream<AuthEvent> get events => controller.stream;

  @override
  Future<String?> activeCoupleId(String userId) async {
    if (coupleFailure case final error?) throw error;
    return coupleId;
  }

  String? pairingKey;
  String? joined;

  @override
  Future<String?> joinedAt(String userId, String coupleId) async => joined;

  @override
  Future<String?> pairing(String userId, String coupleId) async => pairingKey;

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
    required String locale,
  }) async {
    _record('signUp $email $displayName $locale');
    return false;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _record('signIn $email');
    emit(testUser);
  }

  @override
  Future<void> sendPasswordReset(String email) async => _record('reset $email');

  @override
  Future<bool> verifyCode({
    required String email,
    required String code,
    required AuthCodePurpose purpose,
  }) async {
    _record('verify ${purpose.name} $email $code');
    if (purpose == AuthCodePurpose.recovery) emit(testUser, recovery: true);
    return !secondCodeNeeded;
  }

  @override
  Future<void> updatePassword(String password) async => _record('password');

  @override
  Future<void> changeEmail(String email) async => _record('change $email');

  @override
  Future<void> signOut() async {
    _record('signOut');
    emit(null);
  }

  AppException? deleteFailure;
  Completer<void>? deleteGate;
  bool exists = true;
  AppException? existsFailure;

  @override
  Future<void> deleteAccount(String password) async {
    _record('delete $password');
    await deleteGate?.future;
    if (deleteFailure case final error?) throw error;
  }

  @override
  Future<bool> accountExists() async {
    if (existsFailure case final error?) throw error;
    return exists;
  }
}
