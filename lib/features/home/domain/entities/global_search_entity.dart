import 'package:equatable/equatable.dart';

enum SearchScope { all, product, garage, iot }

/// Semantic destination of a search result. Presentation maps it to a route,
/// so domain/data never depend on navigation (Inward Dependency Rule).
enum SearchDestination { mallCatalog, garageBooking, ticketLookup, accessories, smartLampStudio }

class SearchResultItemEntity extends Equatable {
  final String id;
  final String title;
  final String subtitle;
  final SearchScope scope;
  final String badgeLabel;
  final int? price;
  final SearchDestination destination;

  const SearchResultItemEntity({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.scope,
    required this.badgeLabel,
    this.price,
    required this.destination,
  });

  @override
  List<Object?> get props => [id, title, subtitle, scope, badgeLabel, price, destination];
}

class GlobalSearchCatalogEntity extends Equatable {
  final List<String> popularQueries;
  final List<SearchResultItemEntity> items;

  const GlobalSearchCatalogEntity({
    required this.popularQueries,
    required this.items,
  });

  @override
  List<Object?> get props => [popularQueries, items];
}
