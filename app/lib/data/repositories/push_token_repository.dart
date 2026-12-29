/// Where this device's push token is kept so the server can reach it.
abstract class PushTokenRepository {
  Future<void> register(String token);

  Future<void> remove(String token);
}
