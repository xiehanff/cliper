import 'package:cliper/domain/entities/clipboard_item.dart';
import 'package:cliper/domain/enums/clipboard_item_type.dart';
import 'package:cliper/presentation/widgets/item_list/time_formatter.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_services.dart';
import '../helpers/widget_test_app.dart';

void main() {
  const transparentPngDataUrl = 'data:image/png;base64,'
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jx7cAAAAASUVORK5CYII=';

  testWidgets('item list renders text, image and file items', (tester) async {
    final controller = createTestController();
    controller.addClipboardItem(
      const ClipboardItem(
        id: 'text-1',
        type: ClipboardItemType.text,
        text: 'Hello world',
        timestamp: 1700000000000,
      ),
    );
    controller.addClipboardItem(
      const ClipboardItem(
        id: 'image-1',
        type: ClipboardItemType.image,
        image: transparentPngDataUrl,
        timestamp: 1700000000001,
      ),
    );
    controller.addClipboardItem(
      const ClipboardItem(
        id: 'file-1',
        type: ClipboardItemType.file,
        files: ['/tmp/a.txt', '/tmp/b.txt'],
        timestamp: 1700000000002,
      ),
    );

    await tester.pumpWidget(buildTestableWidget(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Hello world'), findsOneWidget);
    expect(find.textContaining('/tmp/a.txt'), findsOneWidget);
    expect(find.text('Image'), findsOneWidget);
    expect(find.textContaining('/tmp/b.txt'), findsOneWidget);
  });

  testWidgets('close buttons stay visible without hover moving either card',
      (tester) async {
    final controller = createTestController();
    const first = ClipboardItem(
      id: 'first',
      type: ClipboardItemType.text,
      text: 'First clip',
      timestamp: 1700000000000,
    );
    const second = ClipboardItem(
      id: 'second',
      type: ClipboardItemType.text,
      text: 'Second clip',
      timestamp: 1700000060000,
    );
    controller.addClipboardItem(first);
    controller.addClipboardItem(second);
    await tester.pumpWidget(buildTestableWidget(controller: controller));
    await tester.pumpAndSettle();

    Finder inCard(ClipboardItem item, Finder matching) => find.descendant(
          of: find.byKey(ValueKey(item.id)),
          matching: matching,
        );

    final firstClose = inCard(first, find.byIcon(Icons.close));
    final secondClose = inCard(second, find.byIcon(Icons.close));
    final firstTime =
        inCard(first, find.text(formatTimestamp(first.timestamp)));
    final secondTime =
        inCard(second, find.text(formatTimestamp(second.timestamp)));
    expect(firstClose, findsOneWidget);
    expect(secondClose, findsOneWidget);

    final tracked = [firstClose, secondClose, firstTime, secondTime];
    final initialRects = tracked.map(tester.getRect).toList();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(() => mouse.removePointer());

    for (final item in [first, second]) {
      await mouse.moveTo(tester.getCenter(find.text(item.text)));
      await tester.pumpAndSettle();
      expect(tracked.map(tester.getRect).toList(), initialRects);
    }
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(tracked.map(tester.getRect).toList(), initialRects);

    await tester.tap(firstClose);
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    expect(find.text(first.text), findsNothing);
    expect(find.text(second.text), findsOneWidget);
    expect(secondClose, findsOneWidget);
  });
}
