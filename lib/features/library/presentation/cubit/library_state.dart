import 'package:equatable/equatable.dart';
import '../../../../models/reading_entry.dart';

sealed class LibraryState extends Equatable {
  const LibraryState();

  @override
  List<Object?> get props => [];
}

final class LibraryInitial extends LibraryState {
  const LibraryInitial();
}

final class LibraryLoading extends LibraryState {
  const LibraryLoading();
}

final class LibraryLoaded extends LibraryState {
  const LibraryLoaded({
    required this.entries,
    this.hasMore = false,
    this.page = 0,
    this.query,
  });

  final List<ReadingEntry> entries;
  final bool hasMore;
  final int page;
  final String? query;

  LibraryLoaded copyWith({
    List<ReadingEntry>? entries,
    bool? hasMore,
    int? page,
    String? query,
  }) {
    return LibraryLoaded(
      entries: entries ?? this.entries,
      hasMore: hasMore ?? this.hasMore,
      page: page ?? this.page,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [entries, hasMore, page, query];
}

final class LibraryError extends LibraryState {
  const LibraryError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
