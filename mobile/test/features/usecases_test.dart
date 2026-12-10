// Unit test lapisan domain: setiap use case harus meneruskan parameternya ke
// repository dengan benar dan mengembalikan hasil (atau galat) apa adanya.
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bisindo_translator/core/errors/failures.dart';
import 'package:bisindo_translator/core/utils/use_case.dart';
import 'package:bisindo_translator/features/auth/domain/entities/user_entity.dart';
import 'package:bisindo_translator/features/auth/domain/repositories/auth_repository.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/change_password_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/check_email_verified_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/login_with_email_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/logout_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/reauthenticate_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/register_with_email_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/send_password_reset_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/send_verification_email_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/set_password_usecase.dart';
import 'package:bisindo_translator/features/auth/domain/usecases/sign_in_with_google_usecase.dart';
import 'package:bisindo_translator/features/dictionary/domain/models/dictionary_item.dart';
import 'package:bisindo_translator/features/dictionary/domain/repositories/dictionary_repository.dart';
import 'package:bisindo_translator/features/dictionary/domain/usecases/get_dictionary_item_by_id_usecase.dart';
import 'package:bisindo_translator/features/dictionary/domain/usecases/get_dictionary_items_usecase.dart';
import 'package:bisindo_translator/features/dictionary/domain/usecases/sync_dictionary_usecase.dart';
import 'package:bisindo_translator/features/history/domain/models/history_item.dart';
import 'package:bisindo_translator/features/history/domain/models/history_owner.dart';
import 'package:bisindo_translator/features/history/domain/repositories/history_repository.dart';
import 'package:bisindo_translator/features/history/domain/usecases/add_history_item_usecase.dart';
import 'package:bisindo_translator/features/history/domain/usecases/clear_history_usecase.dart';
import 'package:bisindo_translator/features/history/domain/usecases/delete_history_item_usecase.dart';
import 'package:bisindo_translator/features/history/domain/usecases/get_local_history_usecase.dart';
import 'package:bisindo_translator/features/history/domain/usecases/sync_history_usecase.dart';

const _user = UserEntity(id: 'uid-1', email: 'uji@contoh.com', displayName: 'Uji', isEmailVerified: true, hasPassword: true);
const _gagal = ServerFailure('gagal uji');

/// Repository palsu: mencatat panggilan terakhir dan argumennya.
class _FakeAuth implements AuthRepository {
  String? dipanggil;
  Map<String, Object?> args = {};
  bool gagal = false;
  UserEntity? current = _user;

  Either<Failure, T> _hasil<T>(T nilai) => gagal ? const Left(_gagal) : Right(nilai);

  @override
  Stream<UserEntity?> get authStateChanges => const Stream.empty();
  @override
  UserEntity? get currentUser => current;

  @override
  Future<Either<Failure, UserEntity>> loginWithEmail({required String email, required String password}) async {
    dipanggil = 'login';
    args = {'email': email, 'password': password};
    return _hasil(_user);
  }

  @override
  Future<Either<Failure, UserEntity>> registerWithEmail({required String name, required String email, required String password}) async {
    dipanggil = 'register';
    args = {'name': name, 'email': email, 'password': password};
    return _hasil(_user);
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async {
    dipanggil = 'google';
    return _hasil(_user);
  }

  @override
  Future<Either<Failure, void>> sendVerificationEmail({required String email, required String password}) async {
    dipanggil = 'kirimVerifikasi';
    args = {'email': email, 'password': password};
    return _hasil(null);
  }

  @override
  Future<Either<Failure, bool>> checkEmailVerified({required String email, required String password}) async {
    dipanggil = 'cekVerifikasi';
    args = {'email': email, 'password': password};
    return _hasil(true);
  }

  @override
  Future<Either<Failure, void>> sendPasswordReset({required String email}) async {
    dipanggil = 'reset';
    args = {'email': email};
    return _hasil(null);
  }

  @override
  Future<Either<Failure, void>> reauthenticate({required String password}) async {
    dipanggil = 'reauth';
    args = {'password': password};
    return _hasil(null);
  }

  @override
  Future<Either<Failure, void>> changePassword({required String currentPassword, required String newPassword}) async {
    dipanggil = 'gantiPassword';
    args = {'lama': currentPassword, 'baru': newPassword};
    return _hasil(null);
  }

  @override
  Future<Either<Failure, void>> setPassword({required String newPassword}) async {
    dipanggil = 'buatPassword';
    args = {'baru': newPassword};
    return _hasil(null);
  }

  @override
  Future<Either<Failure, void>> logout() async {
    dipanggil = 'logout';
    return _hasil(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _item = HistoryItem(title: 'A', type: 'Huruf', category: 'Teks', mode: 'BISINDO → Teks', timestamp: '2026-12-09T10:00:00', confidence: 0.9);
const _owner = HistoryOwner(uid: 'uid-1');

class _FakeHistory implements HistoryRepository {
  String? dipanggil;
  HistoryOwner? owner;
  HistoryItem? item;
  bool gagal = false;

  Either<Failure, T> _hasil<T>(T nilai) => gagal ? const Left(_gagal) : Right(nilai);

  @override
  Future<Either<Failure, List<HistoryItem>>> getLocal(HistoryOwner? o) async {
    dipanggil = 'getLocal';
    owner = o;
    return _hasil(const [_item]);
  }

  @override
  Future<Either<Failure, HistoryLoadResult>> sync(HistoryOwner? o) async {
    dipanggil = 'sync';
    owner = o;
    return _hasil(const HistoryLoadResult([_item], syncError: 'server mati'));
  }

  @override
  Future<Either<Failure, HistoryItem>> add(HistoryOwner? o, HistoryItem i) async {
    dipanggil = 'add';
    owner = o;
    item = i;
    return _hasil(i);
  }

  @override
  Future<Either<Failure, void>> delete(HistoryOwner? o, HistoryItem i) async {
    dipanggil = 'delete';
    owner = o;
    item = i;
    return _hasil(null);
  }

  @override
  Future<Either<Failure, void>> clear(HistoryOwner? o) async {
    dipanggil = 'clear';
    owner = o;
    return _hasil(null);
  }
}

const _huruf = DictionaryItem(id: 'A', title: 'A', description: 'Genggam tangan');

class _FakeDictionary implements DictionaryRepository {
  String? dipanggil;
  Map<String, Object?> args = {};
  bool gagal = false;

  Either<Failure, T> _hasil<T>(T nilai) => gagal ? const Left(_gagal) : Right(nilai);

  @override
  Future<Either<Failure, List<DictionaryItem>>> getItems({DictionaryCategory? category}) async {
    dipanggil = 'getItems';
    args = {'category': category};
    return _hasil(const [_huruf]);
  }

  @override
  Future<Either<Failure, DictionaryItem?>> getItemById(String id, {bool refreshRemote = true}) async {
    dipanggil = 'getItemById';
    args = {'id': id, 'refreshRemote': refreshRemote};
    return _hasil(_huruf);
  }

  @override
  Future<Either<Failure, List<DictionaryItem>>> syncFromRemote() async {
    dipanggil = 'sync';
    return _hasil(const [_huruf]);
  }
}

void main() {
  group('Use case auth', () {
    late _FakeAuth repo;
    setUp(() => repo = _FakeAuth());

    test('LoginWithEmail meneruskan email dan password', () async {
      final r = await LoginWithEmailUseCase(repo)(const LoginWithEmailParams(email: 'a@b.com', password: 'rahasia1'));
      expect(repo.dipanggil, 'login');
      expect(repo.args, {'email': 'a@b.com', 'password': 'rahasia1'});
      expect(r, const Right<Failure, UserEntity>(_user));
    });

    test('LoginWithEmail meneruskan galat dari repository', () async {
      repo.gagal = true;
      final r = await LoginWithEmailUseCase(repo)(const LoginWithEmailParams(email: 'a@b.com', password: 'x'));
      expect(r.isLeft(), isTrue);
      expect(r.fold((f) => f.message, (_) => ''), 'gagal uji');
    });

    test('RegisterWithEmail meneruskan nama, email, dan password', () async {
      await RegisterWithEmailUseCase(repo)(const RegisterWithEmailParams(name: 'Uji', email: 'a@b.com', password: 'rahasia12'));
      expect(repo.dipanggil, 'register');
      expect(repo.args, {'name': 'Uji', 'email': 'a@b.com', 'password': 'rahasia12'});
    });

    test('SignInWithGoogle memanggil login Google', () async {
      final r = await SignInWithGoogleUseCase(repo)(const NoParams());
      expect(repo.dipanggil, 'google');
      expect(r.isRight(), isTrue);
    });

    test('SendVerificationEmail meneruskan email dan password', () async {
      await SendVerificationEmailUseCase(repo)(const SendVerificationEmailParams(email: 'a@b.com', password: 'p'));
      expect(repo.dipanggil, 'kirimVerifikasi');
      expect(repo.args['email'], 'a@b.com');
    });

    test('CheckEmailVerified mengembalikan status verifikasi', () async {
      final r = await CheckEmailVerifiedUseCase(repo)(const CheckEmailVerifiedParams(email: 'a@b.com', password: 'p'));
      expect(repo.dipanggil, 'cekVerifikasi');
      expect(r, const Right<Failure, bool>(true));
    });

    test('SendPasswordReset meneruskan email', () async {
      await SendPasswordResetUseCase(repo)(const SendPasswordResetParams(email: 'a@b.com'));
      expect(repo.dipanggil, 'reset');
      expect(repo.args, {'email': 'a@b.com'});
    });

    test('Reauthenticate meneruskan password saat ini', () async {
      await ReauthenticateUseCase(repo)(const ReauthenticateParams(password: 'lama123'));
      expect(repo.dipanggil, 'reauth');
      expect(repo.args, {'password': 'lama123'});
    });

    test('ChangePassword meneruskan password lama dan baru', () async {
      await ChangePasswordUseCase(repo)(const ChangePasswordParams(currentPassword: 'lama123', newPassword: 'baru1234'));
      expect(repo.dipanggil, 'gantiPassword');
      expect(repo.args, {'lama': 'lama123', 'baru': 'baru1234'});
    });

    test('SetPassword meneruskan password baru (akun Google)', () async {
      await SetPasswordUseCase(repo)(const SetPasswordParams(newPassword: 'baru1234'));
      expect(repo.dipanggil, 'buatPassword');
      expect(repo.args, {'baru': 'baru1234'});
    });

    test('Logout memanggil logout dan meneruskan galat', () async {
      repo.gagal = true;
      final r = await LogoutUseCase(repo)(const NoParams());
      expect(repo.dipanggil, 'logout');
      expect(r.isLeft(), isTrue);
    });

    test('GetCurrentUser mengembalikan pengguna saat ini atau null', () {
      expect(GetCurrentUserUseCase(repo)(), _user);
      repo.current = null;
      expect(GetCurrentUserUseCase(repo)(), isNull);
    });

    test('Parameter dengan nilai sama dianggap sama (Equatable)', () {
      expect(const LoginWithEmailParams(email: 'a', password: 'b'), const LoginWithEmailParams(email: 'a', password: 'b'));
      expect(const ChangePasswordParams(currentPassword: 'a', newPassword: 'b') == const ChangePasswordParams(currentPassword: 'a', newPassword: 'c'), isFalse);
    });
  });

  group('Use case riwayat', () {
    late _FakeHistory repo;
    setUp(() => repo = _FakeHistory());

    test('GetLocalHistory mengambil riwayat milik pengguna', () async {
      final r = await GetLocalHistoryUseCase(repo)(const GetLocalHistoryParams(owner: _owner));
      expect(repo.dipanggil, 'getLocal');
      expect(repo.owner, _owner);
      expect(r.getOrElse(() => []), [_item]);
    });

    test('SyncHistory mengembalikan daftar beserta galat sinkronisasi', () async {
      final r = await SyncHistoryUseCase(repo)(const SyncHistoryParams(owner: _owner));
      final hasil = r.getOrElse(() => const HistoryLoadResult([]));
      expect(repo.dipanggil, 'sync');
      expect(hasil.items, [_item]);
      expect(hasil.syncError, 'server mati');
    });

    test('AddHistoryItem menyimpan item untuk pengguna', () async {
      final r = await AddHistoryItemUseCase(repo)(const AddHistoryItemParams(owner: _owner, item: _item));
      expect(repo.dipanggil, 'add');
      expect(repo.item, _item);
      expect(r.isRight(), isTrue);
    });

    test('AddHistoryItem tanpa login tetap diteruskan dengan owner null', () async {
      await AddHistoryItemUseCase(repo)(const AddHistoryItemParams(item: _item));
      expect(repo.owner, isNull);
    });

    test('DeleteHistoryItem menghapus item yang dipilih', () async {
      await DeleteHistoryItemUseCase(repo)(const DeleteHistoryItemParams(owner: _owner, item: _item));
      expect(repo.dipanggil, 'delete');
      expect(repo.item, _item);
    });

    test('ClearHistory mengosongkan riwayat dan meneruskan galat', () async {
      repo.gagal = true;
      final r = await ClearHistoryUseCase(repo)(const ClearHistoryParams(owner: _owner));
      expect(repo.dipanggil, 'clear');
      expect(r.isLeft(), isTrue);
    });
  });

  group('Use case kamus', () {
    late _FakeDictionary repo;
    setUp(() => repo = _FakeDictionary());

    test('GetDictionaryItems meneruskan kategori', () async {
      final r = await GetDictionaryItemsUseCase(repo)(const GetDictionaryItemsParams(category: DictionaryCategory.huruf));
      expect(repo.dipanggil, 'getItems');
      expect(repo.args['category'], DictionaryCategory.huruf);
      expect(r.getOrElse(() => []), [_huruf]);
    });

    test('GetDictionaryItemById memakai refreshRemote true secara bawaan', () async {
      await GetDictionaryItemByIdUseCase(repo)(const GetDictionaryItemByIdParams(id: 'A'));
      expect(repo.args, {'id': 'A', 'refreshRemote': true});
    });

    test('GetDictionaryItemById bisa tanpa memperbarui dari server', () async {
      await GetDictionaryItemByIdUseCase(repo)(const GetDictionaryItemByIdParams(id: 'B', refreshRemote: false));
      expect(repo.args, {'id': 'B', 'refreshRemote': false});
    });

    test('SyncDictionary memanggil sinkronisasi server dan meneruskan galat', () async {
      repo.gagal = true;
      final r = await SyncDictionaryUseCase(repo)(const NoParams());
      expect(repo.dipanggil, 'sync');
      expect(r.isLeft(), isTrue);
    });
  });
}
