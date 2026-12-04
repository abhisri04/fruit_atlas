import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../services/own_books_service.dart';
import '../../services/progress_service.dart';

/// "Not listed? Add your own": for books the catalogue doesn't have yet.
class AddOwnBookTile extends StatelessWidget {
  final BookCatalogue catalogue;

  /// What the person was searching for, to save retyping it.
  final String title, author;
  final ValueChanged<Book> onAdded;

  const AddOwnBookTile({
    super.key,
    required this.catalogue,
    required this.onAdded,
    this.title = '',
    this.author = '',
  });

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      key: const ValueKey('book-add-own'),
      leading: const Icon(Icons.edit_outlined),
      title: const Text('Not listed? Add your own'),
      subtitle: const Text('Any book you\'ve read or want to read'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final book = await addOwnBook(
          context,
          catalogue,
          title: title,
          author: author,
        );
        if (book != null) onAdded(book);
      },
    ),
  );
}

/// Asks for a title and author, then puts the book on the person's shelf.
Future<Book?> addOwnBook(
  BuildContext context,
  BookCatalogue catalogue, {
  String title = '',
  String author = '',
}) async {
  final titleField = TextEditingController(text: title.trim());
  final authorField = TextEditingController(text: author.trim());
  var language = BookLanguage.english;
  var status = BookStatus.read;
  const statuses = {
    BookStatus.read: 'Read',
    BookStatus.currentlyReading: 'Reading',
    BookStatus.wantToRead: 'Want to read',
  };
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) {
        final ready =
            titleField.text.trim().isNotEmpty &&
            authorField.text.trim().isNotEmpty;
        return AlertDialog(
          title: const Text('Add your own book'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const ValueKey('own-book-title'),
                  controller: titleField,
                  autofocus: title.isEmpty,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Title'),
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey('own-book-author'),
                  controller: authorField,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Author'),
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final value in BookLanguage.values)
                      ChoiceChip(
                        label: Text(value.label),
                        selected: language == value,
                        onSelected: (_) =>
                            setDialogState(() => language = value),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in statuses.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: status == entry.key,
                        onSelected: (_) =>
                            setDialogState(() => status = entry.key),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('own-book-save'),
              onPressed: ready ? () => Navigator.pop(context, true) : null,
              child: const Text('Add'),
            ),
          ],
        );
      },
    ),
  );
  if (ok != true) return null;
  final book = await OwnBooksService.add(
    title: titleField.text,
    author: authorField.text,
    language: language,
    knownAuthors: catalogue.authors,
  );
  await ProgressService.setBookStatus(
    book: book,
    status: status,
    language: language,
  );
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added "${book.canonicalTitle}" to your books')),
    );
  }
  return book;
}
