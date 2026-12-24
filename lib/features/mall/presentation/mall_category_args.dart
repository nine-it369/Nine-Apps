/// `extra` of the catalog route: its title and the order it opens with.
class MallCategoryArgs {
  final String title;
  final bool newestFirst;
  final bool popularFirst;

  const MallCategoryArgs({
    required this.title,
    this.newestFirst = false,
    this.popularFirst = false,
  });
}
