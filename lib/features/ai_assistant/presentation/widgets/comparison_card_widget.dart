import 'package:flutter/material.dart';

import '../../config/ai_config.dart';
import '../../domain/entities/comparison_table.dart';

class ComparisonCardWidget extends StatelessWidget {
  final ComparisonTable table;

  const ComparisonCardWidget({super.key, required this.table});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Product comparison',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: Color(0xFF151D51),
              ),
            ),
            if (table.useCases.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Use cases: ${table.useCases.join('; ')}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20,
                headingRowHeight: 36,
                dataRowMinHeight: 36,
                dataRowMaxHeight: 72,
                columns: [
                  const DataColumn(label: Text('Spec')),
                  ...table.products.map(
                    (p) => DataColumn(
                      label: SizedBox(
                        width: 110,
                        child: Text(
                          p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
                rows: table.specRows.map((row) {
                  return DataRow(
                    cells: [
                      DataCell(Text(row.label)),
                      ...row.values.map(
                        (v) => DataCell(
                          SizedBox(
                            width: 110,
                            child: Text(
                              v.isEmpty
                                  ? AiConfig.informationNotAvailable
                                  : v,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
            if (table.pros.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Pros',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              ...table.pros.map((p) {
                final name = table.products
                    .firstWhere(
                      (prod) => prod.id == p.productId,
                      orElse: () => table.products.first,
                    )
                    .name;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '$name: ${p.items.join('; ')}',
                    style: const TextStyle(fontSize: 13),
                  ),
                );
              }),
            ],
            if (table.cons.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Cons',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              ...table.cons.map((p) {
                final name = table.products
                    .firstWhere(
                      (prod) => prod.id == p.productId,
                      orElse: () => table.products.first,
                    )
                    .name;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '$name: ${p.items.join('; ')}',
                    style: const TextStyle(fontSize: 13),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
