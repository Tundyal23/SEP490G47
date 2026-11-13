import 'package:flutter/material.dart';

/// Keeps an admin table as wide as its panel while allowing horizontal
/// scrolling when the columns need more space on smaller screens.
class AdminFullWidthTable extends StatelessWidget {
  const AdminFullWidthTable({super.key, required this.table});

  final DataTable table;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: constraints.maxWidth),
        child: table,
      ),
    ),
  );
}
