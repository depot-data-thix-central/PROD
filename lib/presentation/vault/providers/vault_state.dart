import 'package:freezed_annotation/freezed_annotation.dart';

part 'vault_state.freezed.dart';

@freezed
class VaultState with _$VaultState {
  const VaultState._();

  const factory VaultState({
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> documents,
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> folders,
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> sentShares,
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> receivedShares,
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> auditLog,
    @Default(false) bool isLoading,
    @Default(false) bool isUploading,
    @Default(false) bool isSending,
    String? error,
    String? folderFilter,
    @Default('') String searchQuery,   // ✅ FIX : @Default('') au lieu de = ''
  }) = _VaultState;
}
