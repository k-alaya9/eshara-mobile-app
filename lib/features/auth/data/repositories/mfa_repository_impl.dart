import '../../domain/entities/mfa.dart';
import '../../domain/repositories/mfa_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import 'auth_repository_impl.dart';

class MfaRepositoryImpl implements MfaRepository {
  MfaRepositoryImpl({required this.remote, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AuthRemoteDataSource remote;
  final DateTime Function() _clock;

  @override
  Future<MfaStatus> status() async {
    final dto = await remote.mfaStatus();
    return MfaStatus(
      totpEnabled: dto.totpEnabled,
      enabledAt: dto.enabledAt == null
          ? null
          : DateTime.tryParse(dto.enabledAt!)?.toUtc(),
      recoveryCodesLeft: dto.recoveryCodesLeft ?? 0,
      required: dto.required ?? false,
      setupPending: dto.setupPending ?? false,
    );
  }

  @override
  Future<TotpSetup> startSetup({
    required String password,
    SecondFactor? factor,
  }) async {
    final dto = await remote.startTotpSetup(
      password: password,
      totpCode: _clean(factor?.totpCode),
      recoveryCode: _clean(factor?.recoveryCode),
    );
    return AuthRepositoryImpl.totpSetupOf(dto, now: _clock());
  }

  @override
  Future<List<String>> confirmSetup(String totpCode) =>
      remote.confirmTotpSetup(totpCode.trim());

  @override
  Future<void> disable({
    required String password,
    required SecondFactor factor,
  }) {
    return remote.disableTotp(
      password: password,
      totpCode: _clean(factor.totpCode),
      recoveryCode: _clean(factor.recoveryCode),
    );
  }

  @override
  Future<List<String>> regenerateRecoveryCodes(SecondFactor factor) {
    return remote.regenerateRecoveryCodes(
      totpCode: _clean(factor.totpCode),
      recoveryCode: _clean(factor.recoveryCode),
    );
  }

  static String? _clean(String? code) {
    final value = code?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}
