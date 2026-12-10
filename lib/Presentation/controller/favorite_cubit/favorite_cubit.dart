import 'package:e_commerce_app/data/repositories/auth_repository_impl.dart';
import 'package:e_commerce_app/data/repositories/favorite_repository_impl.dart';
import 'package:e_commerce_app/domain/entities/product.dart';
import 'package:e_commerce_app/domain/repositories/auth_repository.dart';
import 'package:e_commerce_app/domain/repositories/favorite_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'favorite_state.dart';

class FavoriteCubit extends Cubit<FavoriteState> {
  FavoriteCubit({
    FavoriteRepository? favoriteRepository,
    AuthRepository? authRepository,
  }) : _favoriteRepository = favoriteRepository ?? FavoriteRepositoryImpl(),
       _authRepository = authRepository ?? AuthRepositoryImpl(),
       super(FavoriteInitial());

  final FavoriteRepository _favoriteRepository;
  final AuthRepository _authRepository;

  List<Product> _cachedFavorites = [];

  List<Product> get favorites => List.unmodifiable(_cachedFavorites);

  bool isFavorite(String productId) {
    return _cachedFavorites.any((p) => p.id == productId);
  }

  void clearFavorites() {
    _cachedFavorites = [];
    emit(FavoriteLoaded(const []));
  }

  Future<void> getFavoriteProducts() async {
    final currentUserId = _authRepository.currentUserId;
    if (currentUserId == null) {
      _cachedFavorites = [];
      emit(FavoriteLoaded(const []));
      return;
    }

    if (_cachedFavorites.isEmpty) {
      emit(FavoriteLoading());
    }

    try {
      final favoriteProducts = await _favoriteRepository.getFavorites(
        currentUserId,
      );
      _cachedFavorites = List<Product>.from(favoriteProducts);
      if (isClosed) return;
      emit(FavoriteLoaded(List.unmodifiable(_cachedFavorites)));
    } catch (e) {
      if (isClosed) return;
      if (_cachedFavorites.isNotEmpty) {
        emit(FavoriteLoaded(List.unmodifiable(_cachedFavorites)));
      } else {
        emit(FavoriteError(e.toString()));
      }
    }
  }

  Future<void> removeFavorite(Product product) async {
    final currentUserId = _authRepository.currentUserId;
    if (currentUserId == null) {
      emit(FavoriteRemoveError('User is not logged in'));
      return;
    }

    // Save previous snapshot for rollback if remote operation fails
    final previousFavorites = List<Product>.from(_cachedFavorites);

    // Optimistic UI update: Remove immediately from memory and emit state (0ms latency)
    _cachedFavorites.removeWhere((p) => p.id == product.id);
    emit(FavoriteLoaded(List.unmodifiable(_cachedFavorites)));

    try {
      await _favoriteRepository.removeFavorite(currentUserId, product.id);
    } catch (e) {
      // Rollback on network or permission failure
      _cachedFavorites = previousFavorites;
      if (isClosed) return;
      emit(FavoriteLoaded(List.unmodifiable(_cachedFavorites)));
      emit(FavoriteRemoveError(e.toString()));
    }
  }

  Future<void> setFavorite(Product product) async {
    final currentUserId = _authRepository.currentUserId;
    if (currentUserId == null) {
      emit(
        SetFavoriteLoadedError(
          error: 'User is not logged in',
          productId: product.id,
        ),
      );
      return;
    }

    // Save previous snapshot for rollback if remote operation fails
    final previousFavorites = List<Product>.from(_cachedFavorites);
    final currentlyFavorite = _cachedFavorites.any((item) => item.id == product.id);

    // Optimistic UI update: Toggle immediately in memory and emit state (0ms latency)
    if (currentlyFavorite) {
      _cachedFavorites.removeWhere((item) => item.id == product.id);
    } else {
      _cachedFavorites.add(product.copyWith(isFavorite: true));
    }
    emit(FavoriteLoaded(List.unmodifiable(_cachedFavorites)));

    // Sync with Firestore asynchronously in background without blocking UI
    try {
      if (currentlyFavorite) {
        await _favoriteRepository.removeFavorite(currentUserId, product.id);
      } else {
        await _favoriteRepository.addFavorite(currentUserId, product);
      }
    } catch (e) {
      // Rollback on network or permission failure
      _cachedFavorites = previousFavorites;
      if (isClosed) return;
      emit(FavoriteLoaded(List.unmodifiable(_cachedFavorites)));
      emit(SetFavoriteLoadedError(error: e.toString(), productId: product.id));
    }
  }
}
