import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('categories show the colour and icon the user picked', (
    tester,
  ) async {
    final repository = InMemoryCategoryTagRepository();
    late BuildContext context;
    await tester.pumpWidget(
      CategoryStyleScope(
        repository: repository,
        child: Builder(
          builder: (inner) {
            context = inner;
            inner.categoryIconKey('Food');
            return const SizedBox();
          },
        ),
      ),
    );

    // Untouched built-ins keep the brand palette.
    expect(context.categoryColor('Food'), AppColors.categoryColor('Food'));

    await repository.addCategory(
      const CategoryItem(
        id: 'cat-fun',
        key: 'Giải trí',
        name: 'Giải trí',
        iconKey: 'gamepad2',
        colorValue: 0xFF7C3AED,
      ),
    );
    await repository.updateCategory(
      InMemoryCategoryTagRepository.defaultCategories.first.copyWith(
        colorValue: 0xFFDC2626,
      ),
    );
    await tester.pump();

    expect(context.categoryColor('Giải trí'), const Color(0xFF7C3AED));
    expect(context.categoryIconKey('Giải trí'), 'gamepad2');
    expect(context.categoryColor('Food'), const Color(0xFFDC2626));
    // A deleted category still draws, in the neutral fallback.
    expect(context.categoryColor('Đã xóa'), AppColors.categoryColor('Đã xóa'));
  });
}
